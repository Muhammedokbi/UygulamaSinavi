import 'dart:math' as math;

import 'abilities.dart';
import 'pet.dart';

/// Mutable combat state for one pet. Only the server mutates this.
class BattleFighter {
  BattleFighter(this.playerId, this.pet)
      : health = pet.maxHealth.toDouble(),
        energy = pet.maxEnergy.toDouble();

  final String playerId;
  final PetStats pet;
  double health;
  double energy;
  double shield = 0;
  double shieldUntil = 0;
  final Map<String, double> _readyAt = {};

  bool get isAlive => health > 0;

  double cooldownRemaining(String abilityId, double now) =>
      math.max(0.0, (_readyAt[abilityId] ?? 0.0) - now);

  bool isReady(String abilityId, double now) =>
      cooldownRemaining(abilityId, now) <= 0;

  void markUsed(String abilityId, double now, double cooldown) {
    _readyAt[abilityId] = now + cooldown;
  }

  Map<String, dynamic> toJson(double now) => {
        'playerId': playerId,
        'health': health,
        'maxHealth': pet.maxHealth,
        'energy': energy,
        'maxEnergy': pet.maxEnergy,
        'shield': shield,
        'cooldowns': {
          for (final id in abilityCatalog.keys) id: cooldownRemaining(id, now),
        },
        'pet': pet.toJson(),
      };
}

enum CastError {
  battleOver,
  unknownPlayer,
  unknownAbility,
  fighterDown,
  onCooldown,
  notEnoughEnergy,
}

class CastResult {
  const CastResult._(this.ok, this.error, this.damage, this.absorbed);
  const CastResult.success({double damage = 0.0, double absorbed = 0.0})
      : this._(true, null, damage, absorbed);
  const CastResult.failure(CastError error) : this._(false, error, 0.0, 0.0);

  final bool ok;
  final CastError? error;
  final double damage;
  final double absorbed;
}

/// Authoritative two-player real-time battle. All rules live here so the
/// server and the tests share exactly one implementation.
class Battle {
  Battle({
    required this.id,
    required String firstId,
    required PetStats firstPet,
    required String secondId,
    required PetStats secondPet,
  })  : first = BattleFighter(firstId, firstPet),
        second = BattleFighter(secondId, secondPet);

  static const double matchDuration = 90;
  static const double shieldDuration = 3;

  final String id;
  final BattleFighter first;
  final BattleFighter second;
  double elapsed = 0;
  bool isOver = false;
  String? winnerId;
  final List<Map<String, dynamic>> _events = [];

  Iterable<String> get playerIds => [first.playerId, second.playerId];

  bool includes(String playerId) =>
      first.playerId == playerId || second.playerId == playerId;

  BattleFighter fighterFor(String playerId) =>
      first.playerId == playerId ? first : second;

  BattleFighter opponentOf(String playerId) =>
      first.playerId == playerId ? second : first;

  CastResult cast(String playerId, String abilityId) {
    if (isOver) return const CastResult.failure(CastError.battleOver);
    if (!includes(playerId)) {
      return const CastResult.failure(CastError.unknownPlayer);
    }
    final ability = abilityCatalog[abilityId];
    if (ability == null) {
      return const CastResult.failure(CastError.unknownAbility);
    }
    final caster = fighterFor(playerId);
    if (!caster.isAlive) return const CastResult.failure(CastError.fighterDown);
    if (!caster.isReady(abilityId, elapsed)) {
      return const CastResult.failure(CastError.onCooldown);
    }
    if (caster.energy < ability.energyCost) {
      return const CastResult.failure(CastError.notEnoughEnergy);
    }

    caster.energy -= ability.energyCost;
    caster.markUsed(abilityId, elapsed, ability.cooldown);

    return switch (ability.kind) {
      AbilityKind.strike => _strike(caster, opponentOf(playerId), ability),
      AbilityKind.shield => _shield(caster, ability),
    };
  }

  CastResult _strike(BattleFighter caster, BattleFighter target, Ability ability) {
    final raw = ability.power + caster.pet.strength * 0.4;
    final reduced = raw * (1 - target.pet.damageReduction);
    final absorbed = math.min(target.shield, reduced);
    target.shield -= absorbed;
    final taken = reduced - absorbed;
    target.health = math.max(0.0, target.health - taken);
    _events.add({
      'type': 'hit',
      'attackerId': caster.playerId,
      'targetId': target.playerId,
      'damage': taken,
      'absorbed': absorbed,
      'ability': ability.id,
    });
    _checkKnockout();
    return CastResult.success(damage: taken, absorbed: absorbed);
  }

  CastResult _shield(BattleFighter caster, Ability ability) {
    final amount = ability.power + caster.pet.endurance * 0.5;
    caster.shield += amount;
    caster.shieldUntil = elapsed + shieldDuration;
    _events.add({
      'type': 'shield',
      'targetId': caster.playerId,
      'amount': amount,
      'ability': ability.id,
    });
    return CastResult.success(absorbed: amount);
  }

  /// Advances the simulation. Called by the server on a fixed tick.
  void tick(double dt) {
    if (isOver || dt <= 0) return;
    elapsed += dt;
    for (final fighter in [first, second]) {
      fighter.energy = math.min(
        fighter.pet.maxEnergy.toDouble(),
        fighter.energy + fighter.pet.energyRegenPerSecond * dt,
      );
      if (fighter.shield > 0 && elapsed >= fighter.shieldUntil) {
        fighter.shield = 0;
      }
    }
    _checkKnockout();
    if (!isOver && elapsed >= matchDuration) _finishOnTime();
  }

  /// Ends the match when a player leaves without reconnecting in time.
  void forfeit(String playerId) {
    if (isOver || !includes(playerId)) return;
    winnerId = opponentOf(playerId).playerId;
    isOver = true;
  }

  List<Map<String, dynamic>> drainEvents() {
    final out = List<Map<String, dynamic>>.of(_events);
    _events.clear();
    return out;
  }

  void _checkKnockout() {
    if (isOver) return;
    if (!first.isAlive || !second.isAlive) {
      winnerId = first.isAlive
          ? first.playerId
          : (second.isAlive ? second.playerId : null);
      isOver = true;
    }
  }

  void _finishOnTime() {
    final a = first.health / first.pet.maxHealth;
    final b = second.health / second.pet.maxHealth;
    winnerId = a == b ? null : (a > b ? first.playerId : second.playerId);
    isOver = true;
  }

  Map<String, dynamic> toJson() => {
        'battleId': id,
        'elapsed': elapsed,
        'timeLeft': math.max(0.0, matchDuration - elapsed),
        'isOver': isOver,
        'winnerId': winnerId,
        'fighters': [first.toJson(elapsed), second.toJson(elapsed)],
      };
}

/// Client-side read model of a battle snapshot sent by the server.
class FighterSnapshot {
  const FighterSnapshot({
    required this.playerId,
    required this.health,
    required this.maxHealth,
    required this.energy,
    required this.maxEnergy,
    required this.shield,
    required this.cooldowns,
    required this.pet,
  });

  factory FighterSnapshot.fromJson(Map<String, dynamic> json) {
    final cooldownsRaw = json['cooldowns'] as Map<String, dynamic>;
    return FighterSnapshot(
      playerId: json['playerId'] as String,
      health: (json['health'] as num).toDouble(),
      maxHealth: (json['maxHealth'] as num).toDouble(),
      energy: (json['energy'] as num).toDouble(),
      maxEnergy: (json['maxEnergy'] as num).toDouble(),
      shield: (json['shield'] as num).toDouble(),
      cooldowns: cooldownsRaw
          .map((key, value) => MapEntry(key, (value as num).toDouble())),
      pet: PetStats.fromJson(json['pet'] as Map<String, dynamic>),
    );
  }

  final String playerId;
  final double health;
  final double maxHealth;
  final double energy;
  final double maxEnergy;
  final double shield;
  final Map<String, double> cooldowns;
  final PetStats pet;

  double cooldownOf(String abilityId) => cooldowns[abilityId] ?? 0.0;
}

class BattleSnapshot {
  const BattleSnapshot({
    required this.battleId,
    required this.timeLeft,
    required this.isOver,
    required this.winnerId,
    required this.fighters,
  });

  factory BattleSnapshot.fromJson(Map<String, dynamic> json) => BattleSnapshot(
        battleId: json['battleId'] as String,
        timeLeft: (json['timeLeft'] as num).toDouble(),
        isOver: json['isOver'] as bool,
        winnerId: json['winnerId'] as String?,
        fighters: (json['fighters'] as List<dynamic>)
            .map((f) => FighterSnapshot.fromJson(f as Map<String, dynamic>))
            .toList(growable: false),
      );

  final String battleId;
  final double timeLeft;
  final bool isOver;
  final String? winnerId;
  final List<FighterSnapshot> fighters;

  FighterSnapshot fighter(String playerId) =>
      fighters.firstWhere((f) => f.playerId == playerId);

  FighterSnapshot opponent(String playerId) =>
      fighters.firstWhere((f) => f.playerId != playerId);
}

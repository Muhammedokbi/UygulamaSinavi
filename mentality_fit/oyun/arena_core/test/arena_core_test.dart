import 'package:arena_core/arena_core.dart';
import 'package:test/test.dart';

Battle makeBattle() => Battle(
      id: 'test',
      firstId: 'a',
      firstPet: const PetStats(strength: 20, energy: 20, endurance: 10, level: 5),
      secondId: 'b',
      secondPet: const PetStats(strength: 10, energy: 10, endurance: 10, level: 5),
    );

void main() {
  group('PetStats', () {
    test('clamps out-of-range and malformed values', () {
      final pet = PetStats.fromJson({
        'strength': 9999,
        'energy': -5,
        'endurance': 'x',
        'level': 0,
      });
      expect(pet.strength, PetStats.maxStat);
      expect(pet.energy, PetStats.minStat);
      expect(pet.endurance, 0);
      expect(pet.level, 1);
    });

    test('damage reduction is capped at 50%', () {
      const pet = PetStats(strength: 0, energy: 0, endurance: 200);
      expect(pet.damageReduction, 0.5);
    });
  });

  group('Battle rules', () {
    test('abilities respect cooldowns', () {
      final battle = makeBattle();
      expect(battle.cast('a', 'ember_lash').ok, isTrue);
      expect(battle.cast('a', 'ember_lash').error, CastError.onCooldown);
      battle.tick(1.6);
      expect(battle.cast('a', 'ember_lash').ok, isTrue);
    });

    test('abilities require enough energy', () {
      final battle = makeBattle();
      battle.fighterFor('a').energy = 5;
      expect(battle.cast('a', 'ember_lash').error, CastError.notEnoughEnergy);
    });

    test('unknown abilities and strangers are rejected', () {
      final battle = makeBattle();
      expect(battle.cast('a', 'does_not_exist').error, CastError.unknownAbility);
      expect(battle.cast('zz', 'ember_lash').error, CastError.unknownPlayer);
    });

    test('shield absorbs incoming strike damage', () {
      final battle = makeBattle();
      expect(battle.cast('b', 'frost_bulwark').ok, isTrue);
      final maxHealth = battle.fighterFor('b').pet.maxHealth.toDouble();
      expect(battle.cast('a', 'ember_lash').ok, isTrue);
      final defender = battle.fighterFor('b');
      expect(defender.health, maxHealth);
      expect(defender.shield, greaterThan(0));
    });

    test('shield expires after its duration', () {
      final battle = makeBattle();
      battle.cast('b', 'frost_bulwark');
      battle.tick(Battle.shieldDuration + 0.1);
      expect(battle.fighterFor('b').shield, 0);
    });

    test('a knockout ends the match', () {
      final battle = makeBattle();
      battle.fighterFor('b').health = 1;
      battle.cast('a', 'ember_lash');
      expect(battle.isOver, isTrue);
      expect(battle.winnerId, 'a');
    });

    test('forfeit gives the win to the opponent', () {
      final battle = makeBattle();
      battle.forfeit('a');
      expect(battle.isOver, isTrue);
      expect(battle.winnerId, 'b');
    });

    test('time limit is decided by remaining health ratio', () {
      final battle = makeBattle();
      battle.first.health = 50;
      battle.tick(Battle.matchDuration);
      expect(battle.isOver, isTrue);
      expect(battle.winnerId, 'b');
    });

    test('snapshot JSON round-trips', () {
      final battle = makeBattle();
      battle.cast('a', 'ember_lash');
      final snapshot = BattleSnapshot.fromJson(battle.toJson());
      expect(snapshot.fighters.length, 2);
      expect(snapshot.fighter('a').cooldownOf('ember_lash'), greaterThan(0));
    });
  });

  group('RewardCalculator', () {
    test('win rewards are capped', () {
      final rewards = RewardCalculator.forOutcome(won: true, draw: false, level: 100);
      expect(rewards.coins, RewardCalculator.maxCoinsPerMatch);
      expect(rewards.outcome, 'win');
    });

    test('loss still grants participation rewards', () {
      final rewards = RewardCalculator.forOutcome(won: false, draw: false, level: 1);
      expect(rewards.coins, greaterThan(0));
      expect(rewards.outcome, 'loss');
    });
  });

  group('Protocol', () {
    test('parses a valid ability message', () {
      final message = parseClientMessage('{"type":"ability","abilityId":"ember_lash"}');
      expect(message, isA<AbilityMessage>());
    });

    test('rejects unknown and oversized messages', () {
      expect(
        () => parseClientMessage('{"type":"hack"}'),
        throwsA(isA<ProtocolException>()),
      );
      expect(
        () => parseClientMessage('{"type":"ability","abilityId":"${'x' * 5000}"}'),
        throwsA(isA<ProtocolException>()),
      );
    });

    test('server messages encode and parse', () {
      final raw = encodeServerMessage('queued', {'position': 2});
      final parsed = parseServerMessage(raw);
      expect(parsed.type, 'queued');
      expect(parsed.data['position'], 2);
    });
  });
}

import 'dart:async';
import 'dart:math' as math;

import 'package:arena_core/arena_core.dart';

/// Gelen rakibin gücü. Her maçta rastgele seçilir; güçlüyü yenen daha çok altın alır.
enum RakipTuru {
  zayif('Zayıf rakip', .6, .8, 1, 25),
  denk('Denk rakip', .85, 1.15, 1, 45),
  guclu('Güçlü rakip', 1.12, 1.3, 1.5, 20),
  cokGuclu('Çok güçlü rakip', 1.32, 1.5, 2.5, 10);

  const RakipTuru(this.ad, this.enAz, this.enCok, this.altin, this.pay);
  final String ad;

  /// Oyuncunun gücüne oranı ve galibiyet altınının katı.
  final double enAz, enCok, altin;

  /// Yüzde kaç maçta gelir.
  final int pay;

  static RakipTuru sec(math.Random r) {
    var n = r.nextInt(100);
    return values.firstWhere((t) => (n -= t.pay) < 0);
  }
}

/// Arena sunucusunun telefondaki karşılığı (bkz. oyun/server): aynı mesajları
/// yollar, savaşı aynı kurallarla (arena_core) ve aynı 0,1 saniyelik adımla
/// yürütür. Karşıdaki oyuncu yerine bilgisayar oynar.
class LocalArena {
  LocalArena({math.Random? random}) : _random = random ?? math.Random();

  static const playerId = 'me';
  static const rivalId = 'rival';
  static const tickInterval = Duration(milliseconds: 100);

  final math.Random _random;
  final _controller = StreamController<ServerMessage>.broadcast();
  Timer? _search;
  Timer? _ticker;
  Battle? _battle;
  double _rivalWait = 0;

  /// Son bulunan rakip.
  RakipTuru rakip = RakipTuru.denk;

  Stream<ServerMessage> get messages => _controller.stream;

  /// [rivalBase] rakibin gücünü belirler: bkz. rakipTabani.
  void joinQueue(PetStats pet, {PetStats? rivalBase}) {
    if (_battle != null || _search != null) return;
    _send('queued');
    _search = Timer(const Duration(milliseconds: 1500), () {
      _search = null;
      rakip = RakipTuru.sec(_random);
      _battle = Battle(
        id: 'battle-${DateTime.now().microsecondsSinceEpoch}',
        firstId: playerId,
        firstPet: pet,
        secondId: rivalId,
        secondPet: rivalFor(rivalBase ?? pet, _random, rakip),
      );
      _rivalWait = 1.5;
      _send('matched', {'opponentId': rivalId});
      resume();
    });
  }

  void leaveQueue() {
    _search?.cancel();
    _search = null;
  }

  void useAbility(String abilityId) {
    final result = _battle?.cast(playerId, abilityId);
    if (result != null && !result.ok) {
      _send('ability_rejected', {'abilityId': abilityId, 'reason': result.error!.name});
    }
  }

  /// Uygulama arka plana geçince maç durur, dönünce sürer.
  void pause() {
    _ticker?.cancel();
    _ticker = null;
  }

  void resume() {
    if (_battle != null) _ticker ??= Timer.periodic(tickInterval, (_) => _tick());
  }

  /// Maçtan çıkan yenilmiş sayılır; ödül yazılmaz.
  void leaveBattle() {
    pause();
    _battle = null;
  }

  void dispose() {
    leaveQueue();
    leaveBattle();
    unawaited(_controller.close());
  }

  void _tick() {
    final battle = _battle;
    if (battle == null) return;
    final dt = tickInterval.inMilliseconds / 1000;
    battle.tick(dt);
    _rivalWait -= dt;
    if (_rivalWait <= 0) {
      final ability = rivalMove(battle, _random);
      if (ability != null) {
        battle.cast(rivalId, ability);
        _rivalWait = 1.3 + _random.nextDouble() * 1.4;
      }
    }
    _send('state', {'state': battle.toJson(), 'events': battle.drainEvents()});
    if (!battle.isOver) return;
    leaveBattle();
    final won = battle.winnerId == playerId;
    final odul = RewardCalculator.forOutcome(
        won: won, draw: battle.winnerId == null, level: battle.first.pet.level);
    _send('ended', {
      'battleId': battle.id,
      'winnerId': battle.winnerId,
      'rewards': MatchRewards(
        outcome: odul.outcome,
        coins: won ? (odul.coins * rakip.altin).round() : odul.coins,
        xp: odul.xp,
      ).toJson(),
    });
  }

  void _send(String type, [Map<String, dynamic> body = const {}]) {
    // Sunucudaki gibi metinden geçer; ekranlar aynı veriyi okur.
    if (!_controller.isClosed) {
      _controller.add(parseServerMessage(encodeServerMessage(type, body)));
    }
  }
}

/// Oyuncunun gücüne göre rakip.
PetStats rivalFor(PetStats pet, math.Random random, [RakipTuru tur = RakipTuru.denk]) {
  int near(int v) => (v * (tur.enAz + random.nextDouble() * (tur.enCok - tur.enAz))).round();
  return PetStats(
    strength: near(pet.strength),
    energy: near(pet.energy),
    endurance: near(pet.endurance),
    level: pet.level,
  );
}

/// Rakibin sıradaki yeteneği; kullanabileceği yoksa null.
String? rivalMove(Battle battle, math.Random random) {
  final rival = battle.fighterFor(LocalArena.rivalId);
  bool can(String id) =>
      rival.isReady(id, battle.elapsed) && rival.energy >= abilityCatalog[id]!.energyCost;
  final hurt = rival.health < rival.pet.maxHealth * 0.6;
  if (hurt && rival.shield <= 0 && can('frost_bulwark') && random.nextDouble() < 0.4) {
    return 'frost_bulwark';
  }
  if (can('thunder_fang') && random.nextDouble() < 0.5) return 'thunder_fang';
  return can('ember_lash') ? 'ember_lash' : null;
}

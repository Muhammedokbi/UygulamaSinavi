import 'dart:async';
import 'dart:math' as math;

import 'package:arena_core/arena_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/kopru/spor_oyun.dart';
import 'package:mentality_fit/oyun/battle_screen.dart';
import 'package:mentality_fit/oyun/dukkan_screen.dart';
import 'package:mentality_fit/oyun/esya.dart';
import 'package:mentality_fit/oyun/local_arena.dart';
import 'package:mentality_fit/oyun/lobby_screen.dart';
import 'package:mentality_fit/theme.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUp(() => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
      .setMockMethodCallHandler(
          const MethodChannel('mentality_fit/storage'), (_) async => null));

  test('Ejderhanın gücü spor kayıtlarından gelir', () async {
    final s = AppStore();
    await s.load();
    await s.continueAsGuest();
    expect(petOf(s).toJson(), {'strength': 10, 'energy': 10, 'endurance': 10, 'level': 1});
    for (var i = 0; i < 12; i++) {
      await s.addSet(WorkoutSet('squat', 60, 10, DateTime.now()));
    }
    await s.addMeal(MealEntry('Menemen', 203, 11, DateTime.now()));
    // 6 puan setten, 1 puan yemekten, 5 puan antrenman gününden.
    expect(petOf(s).toJson(), {'strength': 16, 'energy': 11, 'endurance': 15, 'level': 2});
  });

  test('Kazançlar hesaba özel saklanır, spor seviyesini değiştirmez', () async {
    final s = AppStore();
    await s.load();
    await s.continueAsGuest();
    await s.addArenaResult(won: true, coins: 64, xp: 31);
    expect((s.arenaWins, s.arenaCoins, s.xp), (1, 64, 0));
    await s.signOut();
    expect(s.arenaCoins, 0);
    await s.continueAsGuest();
    expect((s.arenaWins, s.arenaCoins, s.arenaXp), (1, 64, 31));
  });

  test('Seri bozulunca ejderha zayıflamaz', () async {
    final s = AppStore();
    await s.load();
    await s.continueAsGuest();
    final eski = DateTime.now().subtract(const Duration(days: 30));
    for (var i = 0; i < 4; i++) {
      await s.addSet(WorkoutSet('squat', 60, 10, eski.add(Duration(days: i))));
    }
    s.water[AppStore.dayKey(eski)] = 20;
    expect((s.streak, s.waterStreak), (0, 0));
    expect(petOf(s).toJson(), {'strength': 12, 'energy': 13, 'endurance': 30, 'level': 1});
  });

  test('Dükkan: altın yetmeden alınmaz, alınan takılır ve saklanır', () async {
    final s = AppStore();
    await s.load();
    await s.continueAsGuest();
    final buz = esyaBul('buz_migfer')!, kor = esyaBul('kor_migfer')!, iksir = esyaBul('iksir')!;
    await s.addArenaResult(won: true, coins: 100, xp: 0);
    await s.esyaAl(buz);
    expect((s.arenaCoins, s.arenaOwned.length), (100, 0));

    await s.addArenaResult(won: true, coins: 500, xp: 0);
    await s.esyaAl(buz);
    await s.esyaAl(buz); // ikinci kez para gitmez
    await s.esyaAl(kor); // aynı yere takılan eskisini çıkarır
    await s.esyaAl(iksir);
    expect((s.arenaCoins, s.takilan.single, s.arenaIksir['iksir']), (90, kor, 1));
    final pet = petOf(s);
    expect(kusan(pet, s.takilan).strength, pet.strength + kor.kuvvet);
    expect(kusan(pet, s.iksirler).strength, pet.strength + 10);

    await s.esyaTak(kor);
    expect(s.takilan, isEmpty);
    await s.esyaTak(buz);
    await s.signOut();
    expect((s.arenaOwned.length, s.takilan.length, s.arenaIksir.length), (0, 0, 0));
    await s.continueAsGuest();
    expect((s.arenaOwned.length, s.takilan.single, s.arenaIksir['iksir']), (2, buz, 1));
    await s.iksirKullan();
    await s.iksirKullan();
    expect(s.arenaIksir, isEmpty);
  });

  test('Evreler seviyeyle büyür', () {
    expect([1, 4, 5, 10, 25].map((l) => evreOf(l).boy), [0.7, 0.7, 0.8, 0.9, 1]);
    expect((sonrakiEvre(9)!.seviye, sonrakiEvre(20)), (10, null));
  });

  int kazanilan(PetStats pet, {PetStats? taban, RakipTuru tur = RakipTuru.denk}) {
    var won = 0;
    for (var seed = 0; seed < 300; seed++) {
      final r = math.Random(seed);
      final b = Battle(
          id: '$seed',
          firstId: LocalArena.playerId,
          firstPet: pet,
          secondId: LocalArena.rivalId,
          secondPet: rivalFor(taban ?? pet, r, tur));
      var me = 1.5, rival = 1.5;
      while (!b.isOver) {
        b.tick(0.1);
        if ((me -= 0.1) <= 0) {
          final ok = b.cast(LocalArena.playerId, 'thunder_fang').ok ||
              b.cast(LocalArena.playerId, 'ember_lash').ok;
          if (ok) me = 1.2 + r.nextDouble();
        }
        if ((rival -= 0.1) <= 0) {
          final a = rivalMove(b, r);
          if (a != null && b.cast(LocalArena.rivalId, a).ok) rival = 1.3 + r.nextDouble() * 1.4;
        }
      }
      if (b.winnerId == LocalArena.playerId) won++;
    }
    return won;
  }

  test('Rakip dengeli: çoğu maç kazanılır ama hepsi değil, eşya işe yarar', () {
    for (final v in [10, 20, 80]) {
      final pet = PetStats(strength: v, energy: v, endurance: v, level: 3);
      final sade = kazanilan(pet);
      final az = kusan(pet, [esyaBul('buz_migfer')!, esyaBul('dambil')!]);
      final cok = kusan(pet, [
        for (final id in ['tac', 'kor_zirh', 'kilic', 'madalya', 'gozluk', 'aura_alev']) esyaBul(id)!
      ]);
      final iki = kazanilan(az, taban: rakipTabani(pet, az));
      final tam = kazanilan(cok, taban: rakipTabani(pet, cok));
      // ignore: avoid_print
      print('güç $v: eşyasız $sade, iki eşya $iki, tam donanım $tam / 300');
      if (v == 20) expect(sade, inInclusiveRange(150, 270));
      expect(tam, inInclusiveRange(sade + 1, 298));
    }
  });

  test('Rakip bazen zayıf, bazen çok güçlü; en güçlüsü bile yenilebilir', () {
    final r = math.Random(3), say = <RakipTuru, int>{};
    for (var i = 0; i < 2000; i++) {
      final t = RakipTuru.sec(r);
      say[t] = (say[t] ?? 0) + 1;
    }
    expect(say.length, RakipTuru.values.length);
    expect(say[RakipTuru.zayif], greaterThan(say[RakipTuru.cokGuclu]!));
    const pet = PetStats(strength: 20, energy: 20, endurance: 20, level: 3);
    final sonuc = [for (final t in RakipTuru.values) kazanilan(pet, tur: t)];
    // ignore: avoid_print
    print('${RakipTuru.values.map((t) => t.name).toList()}: $sonuc / 300');
    for (var i = 1; i < sonuc.length; i++) {
      expect(sonuc[i], lessThan(sonuc[i - 1]));
    }
    expect(sonuc.first, greaterThan(240));
    expect(sonuc.last, inInclusiveRange(15, 150));
  });

  testWidgets('Lobiden maça, sonuca ve ödüle', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = AppStore();
    await t.runAsync(() async {
      await s.load();
      await s.continueAsGuest();
    });
    await t.pumpWidget(StoreScope(
        store: s,
        child: MaterialApp(
            theme: buildTheme(), home: const Scaffold(body: LobbyScreen(active: true)))));
    await t.pump();
    await t.tap(find.text('Savaş bul'));
    await t.pump();
    await t.tap(find.text('Aramayı iptal et'));
    await t.pump(const Duration(seconds: 2));
    expect(find.byType(BattleScreen), findsNothing);

    await t.tap(find.text('Savaş bul'));
    await t.pump(const Duration(milliseconds: 1600));
    await t.pump(const Duration(milliseconds: 500));
    await t.pump(const Duration(milliseconds: 500));
    expect(find.textContaining(' rakip'), findsOneWidget);

    // Geri tuşu sorar, "Devam et" maçı sürdürür.
    await t.binding.handlePopRoute();
    await t.pump(const Duration(milliseconds: 400));
    expect(find.text('Maçtan çıkılsın mı?'), findsOneWidget);
    await t.tap(find.text('Devam et'));
    await t.pump(const Duration(milliseconds: 400));

    for (var i = 0; i < 1000 && find.text('Lobiye dön').evaluate().isEmpty; i++) {
      if (i % 5 == 0) await t.tap(find.text('Ember Lash'), warnIfMissed: false);
      await t.pump(const Duration(milliseconds: 100));
    }
    expect(find.text('Lobiye dön'), findsOneWidget);
    expect(s.arenaCoins, greaterThanOrEqualTo(15));
    await t.tap(find.text('Lobiye dön'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(BattleScreen), findsNothing);
    expect(find.textContaining('${s.arenaCoins} altın'), findsWidgets);

    // Dükkan: onay sorulur, altın düşer, eşya takılı görünür.
    unawaited(s.addArenaResult(won: true, coins: 200, xp: 0));
    final para = s.arenaCoins;
    await t.pump();
    await t.ensureVisible(find.text('Dükkan'));
    await t.tap(find.text('Dükkan'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(DukkanScreen), findsOneWidget);
    await t.drag(find.byType(ListView), const Offset(0, -300));
    await t.pump(const Duration(seconds: 1));
    await t.tap(find.text('120 altın'));
    await t.pump(const Duration(milliseconds: 400));
    await t.tap(find.text('Satın al'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(s.arenaCoins, para - 120);
    expect(find.text('Çıkar'), findsOneWidget);
  });
}

import 'dart:math' as math;

import 'package:arena_core/arena_core.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/kopru/spor_oyun.dart';
import 'package:mentality_fit/oyun/battle_screen.dart';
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
    // 6 puan setten, 1 puan yemekten, 3 + 2 puan seri ve haftalık antrenmandan.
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

  test('Rakip dengeli: sürekli saldıran oyuncu çoğu maçı kazanır ama hepsini değil', () {
    var won = 0;
    for (var seed = 0; seed < 300; seed++) {
      final r = math.Random(seed);
      const pet = PetStats(strength: 20, energy: 20, endurance: 20, level: 3);
      final b = Battle(
          id: '$seed',
          firstId: LocalArena.playerId,
          firstPet: pet,
          secondId: LocalArena.rivalId,
          secondPet: rivalFor(pet, r));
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
    printOnFailure('kazanılan $won / 300');
    expect(won, inInclusiveRange(150, 270));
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
    expect(find.text('Rakip'), findsOneWidget);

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
    expect(find.textContaining('${s.arenaCoins} altın'), findsOneWidget);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mentality_fit/tarif_kutusu/clocks.dart';
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart';
import 'package:mentality_fit/tarif_kutusu/models.dart';
import 'package:mentality_fit/tarif_kutusu/store.dart';

import 'kabuk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Book book;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tarifkutusu.welcome': true});
    prefs = await SharedPreferences.getInstance();
    book = await Book.load();
  });
  test('All 16 titles and earned oven finishes survive changes within their own profile', () async {
    final s = AppStore(prefs);
    final ids = book.recipes.map((r) => r.id);
    s.oven = 4;
    expect(s.ovenChoice, 0);
    s.tried.addAll(ids);
    s.tasks.addAll(['pantry-basics', 'cook-from-pantry']);
    s.favorites.addAll(ids.take(10));
    s.pantry.addAll(
      book.recipes
          .expand((r) => r.ingredients.map((i) => i.food))
          .toSet()
          .take(10),
    );
    s.albums['Yaz'] = ids.take(2).toSet();
    s.notes = {for (final k in ids.take(5)) k: 'Deneme'};
    s.journal = {
      for (int i = 1; i <= 7; i++)
        AppStore.day(DateTime(2026, 1, i)): {ids.first},
    };
    s.save();
    expect(s.badges, hasLength(16));
    expect(s.badges, containsAll(badgeKeys));
    s.titleKey = 'master';
    s.favorites.clear();
    s.save();
    await s.flush();
    final restored = AppStore(prefs);
    expect(restored.badges, hasLength(16));
    expect(restored.titleKey, 'master');
    expect(restored.ovenChoice, 4);
    final second = AppStore(prefs, profileId: 'second');
    expect(second.badges, isEmpty);
    expect(second.ovenChoice, 0);
    expect(second.notes, isEmpty);
    expect(second.introduced, isFalse);
  });
  testWidgets(
    'Add a cook, select a favorite and switch back to original profile',
    (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.resetPhysicalSize);
      addTearDown(t.view.resetDevicePixelRatio);
      Future<void> tap(String text) async {
        final f = find.text(text).last;
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await t.pumpWidget(kabuk(Household(book, prefs)));
      await t.pumpAndSettle();
      await tap('Profilim');
      await tap('Profil değiştir veya ekle');
      await tap('Yeni profil');
      await tap('Devam et');
      await t.enterText(find.byType(TextField).last, 'Deniz');
      await tap('Devam et');
      await tap('Devam et');
      await t.enterText(find.byType(TextField).last, 'Menemen');
      await t.pumpAndSettle();
      await tap('Menemen');
      await tap('Keşfetmeye başla');
      final s = t.widget<Home>(find.byType(Home)).s;
      expect(s.name, 'Deniz');
      expect(s.favorites, {'menemen'});
      expect(s.badges, contains('first-favorite'));
      expect(prefs.getString('tarifkutusu.current'), s.profileId);
      expect(menuFor(book, s, 19).first.id, 'menemen');
      await tap('Profilim');
      await tap('Profil değiştir veya ekle');
      await tap('Aşçı');
      final first = t.widget<Home>(find.byType(Home)).s;
      expect(first.profileId, AppStore.primary);
      expect(first.favorites, isEmpty);
      expect(first.badges, isEmpty);
      expect(AppStore(prefs, profileId: s.profileId).favorites, {'menemen'});
      await t.pumpWidget(const SizedBox.shrink());
    },
  );
  testWidgets('Door can reverse and opens on completion with reduced motion', (
    t,
  ) async {
    final clock = KitchenClock('Menemen', 60, 45, null);
    Widget view(bool reduce) => MaterialApp(
      home: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce),
        child: Center(
          child: Oven(id: 'menemen-2', clock: clock, finish: 1),
        ),
      ),
    );
    await t.pumpWidget(view(false));
    await t.tap(find.byType(Oven));
    await t.pump(const Duration(milliseconds: 120));
    expect(find.bySemanticsLabel('Fırın kapağını kapat'), findsOneWidget);
    await t.tap(find.byType(Oven));
    await t.pumpAndSettle();
    expect(find.bySemanticsLabel('Fırın kapağını aç'), findsOneWidget);
    clock.left = 0;
    await t.pumpWidget(view(true));
    expect(find.bySemanticsLabel('Fırın kapağını kapat'), findsOneWidget);
    await t.tap(find.byType(Oven));
    await t.pump();
    expect(find.bySemanticsLabel('Fırın kapağını aç'), findsOneWidget);
  });
}

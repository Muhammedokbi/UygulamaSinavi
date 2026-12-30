import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart';
import 'package:mentality_fit/tarif_kutusu/models.dart';
import 'package:mentality_fit/tarif_kutusu/store.dart';

import 'kabuk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Book b;
  late AppStore s;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tarifkutusu.welcome': true});
    b = await Book.load();
    s = AppStore(await SharedPreferences.getInstance());
  });
  test('Original catalog and Turkish search', () {
    expect(b.recipes.length, 48);
    expect(b.recipes.expand((r) => r.steps).length, 144);
    expect(b.foods.length, 167);
    expect(b.search('Patlican musakka', {}).single.id, 'musakka');
    expect(b.search('ISPANAKLI NOHUT', {}).single.id, 'nohut');
    expect(b.search('patlican', {'Fırında', 'Vejetaryen'}).single.id, 'sebze');
    expect(b.search('', {'30 dk altı'}).every((r) => r.minutes < 30), isTrue);
  });
  test('Pantry complete matches sort first', () {
    final p = {'Eggplant', 'Tomato', 'Onion'};
    expect(b.matches(p).first.id, 'sebze');
    expect(b.get('sebze').missing(p), isEmpty);
    expect(b.get('musakka').missing(p), ['Beef']);
    expect(b.matches({}), isEmpty);
    expect(b.pantryFoods.contains('Oil'), isFalse);
  });
  test('Nutrition, scaling, yield and unknown values match Kotlin', () {
    final r = b.get('musakka'),
        e = RecipeEdit(4),
        edited = RecipeEdit(5, {'Beef': 300});
    expect(r.total(b, 0, edited)! - r.total(b, 0, e)!, closeTo(107.5, .0001));
    expect(r.total(b, 0, RecipeEdit(6, edited.grams)), r.total(b, 0, edited));
    expect(r.weight(edited)!, greaterThan(r.weight(e)!));
    for (final i in r.ingredients) {
      expect(r.scaled(8).amount(i), i.grams * 2);
    }
    expect(r.scaled(100).servings, 24);
    final bulgur = b.get('bulgur');
    expect(bulgur.total(b, 1, RecipeEdit(4)), isNull);
    expect(bulgur.weight(RecipeEdit(4)), isNull);
    expect(bulgur.total(b, 1, RecipeEdit(4, {'Stock': 0})), isNotNull);
  });
  test('State, permanent badges and cooking resume survive reload', () async {
    final r = b.get('sebze');
    for (final food in ['Eggplant', 'Tomato', 'Onion']) {
      s.selectFood(food);
    }
    s.favorite(r);
    s.favorite(r);
    s.markTried(r);
    s.setEdit(r, r.scaled(6));
    s.step(r, 1);
    s.name = 'Deniz';
    s.seal = 'Tomato';
    s.largeText = true;
    s.save();
    await s.flush();
    final loaded = AppStore(await SharedPreferences.getInstance());
    expect(loaded.favorites, isEmpty);
    expect(
      loaded.badges,
      containsAll(['first-favorite', 'first-recipe', 'first-task']),
    );
    expect(loaded.tasks, containsAll(['pantry-basics', 'cook-from-pantry']));
    expect(loaded.sessions[r.id]['step'], 1);
    expect(loaded.edit(r).servings, 6);
    expect(loaded.name, 'Deniz');
    expect(loaded.largeText, isTrue);
    loaded.finish(r);
    await loaded.flush();
    expect(loaded.sessions, isEmpty);
  });
  test('Corrupt state does not crash startup', () async {
    SharedPreferences.setMockInitialValues({'tarifkutusu.v1': 'invalid json'});
    final store = AppStore(await SharedPreferences.getInstance());
    expect(store.name, 'Aşçı');
    expect(store.saveError, isNotNull);
  });
  testWidgets('Archive Turkish search, detail and favorite', (tester) async {
    await tester.pumpWidget(kabuk(TarifApp(book: b, store: s)));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tarifler').last);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextField).first, 'Patlican musakka');
    await tester.pumpAndSettle();
    await tester.ensureVisible(find.text('Patlıcan musakka').last);
    await tester.pumpAndSettle();
    await tester.tap(find.text('Patlıcan musakka').last);
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Pişirmeye başla'),
      180,
      scrollable: find.byType(Scrollable).last,
    );
    expect(find.text('Pişirmeye başla'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.text('Favori'),
      200,
      scrollable: find.byType(Scrollable).last,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Favori'));
    await tester.pumpAndSettle();
    expect(s.favorites, contains('musakka'));
    expect(tester.takeException(), isNull);
  });
  testWidgets('Cooking completion updates persistent achievements', (
    tester,
  ) async {
    final r = b.recipes.first;
    await tester.pumpWidget(MaterialApp(home: Detail(b, s, r, null)));
    await tester.pumpAndSettle();
    await tester.scrollUntilVisible(
      find.text('Patlıcan musakka').first,
      250,
      scrollable: find.byType(Scrollable).first,
    );
    await tester.pumpAndSettle();

    await tester.pumpAndSettle();
    await Scrollable.ensureVisible(
      tester.element(find.text('Pişirmeye başla')),
      alignment: .5,
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Pişirmeye başla'));
    await tester.pumpAndSettle();
    expect(find.text('Adım 1 / 3'), findsOneWidget);
    await tester.tap(find.text('Sonraki adım'));
    await tester.pumpAndSettle();
    expect(s.sessions[r.id]['step'], 1);
    await tester.tap(find.text('Sonraki adım'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Tarifi tamamla'));
    await tester.pumpAndSettle();
    expect(s.tried, contains(r.id));
    expect(s.sessions, isEmpty);
    expect(tester.takeException(), isNull);
  });
  testWidgets('Timer start pause add and reset', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: Scaffold(body: StepTimer(minutes: 1))),
    );
    await tester.tap(find.byTooltip('Zamanlayıcıyı başlat'));
    await tester.pump(const Duration(seconds: 2));
    expect(find.byTooltip('Zamanlayıcıyı duraklat'), findsOneWidget);
    await tester.tap(find.byTooltip('Zamanlayıcıyı duraklat'));
    await tester.pump();
    await tester.tap(find.text('+1 dk'));
    await tester.pump();
    await tester.tap(find.byTooltip('Zamanlayıcıyı sıfırla'));
    await tester.pump();
    expect(find.textContaining('01:00'), findsOneWidget);
    await tester.pumpWidget(const SizedBox.shrink());
  });
}

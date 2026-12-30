import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mentality_fit/theme.dart' show MFColors;
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart';
import 'package:mentality_fit/tarif_kutusu/models.dart';
import 'package:mentality_fit/tarif_kutusu/store.dart';
import 'package:mentality_fit/tarif_kutusu/clocks.dart';

import 'kabuk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppStore s;
  late Book b;
  late SharedPreferences prefs;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tarifkutusu.welcome': true});
    prefs = await SharedPreferences.getInstance();
    s = AppStore(prefs);
    b = await Book.load();
  });
  Future<void> load(WidgetTester t, Widget home, {double width = 390}) async {
    t.view.devicePixelRatio = 1;
    t.view.physicalSize = Size(width, 844);
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await t.pumpWidget(home);
    await t.pumpAndSettle();
  }

  test('Menus vary with time and every recipe has three usable steps and unique assets', () {
    expect(menuFor(b, s, 8).first.category, 'Kahvaltı');
    expect(menuFor(b, s, 17).first.category, 'Tatlı');
    expect(menuFor(b, s, 20).first.category, 'Ana yemek');
    expect(b.recipes.map((r) => r.id).toSet(), hasLength(48));
    expect(
      b.recipes.map((r) => r.credit['sha256']).toSet(),
      hasLength(b.recipes.length),
    );
    for (final r in b.recipes) {
      expect(r.steps, hasLength(3));
      expect(
        r.ingredients.every((i) => b.foods.containsKey(i.food) && i.grams > 0),
        isTrue,
      );
      expect(
        r.steps.every((e) => e.instruction.isNotEmpty && e.cue.isNotEmpty),
        isTrue,
      );
    }
  });
  test(
    'Expiry, rescue, shopping, collections, notes and history survive reload',
    () async {
      final r = b.get('menemen'), today = DateTime.now();
      s.pantry.addAll(['Egg', 'Tomato', 'Pepper']);
      s.expiry['Egg'] = AppStore.day(today.subtract(const Duration(days: 2)));
      s.expiry['Tomato'] = AppStore.day(today);
      expect(s.available, isNot(contains('Egg')));
      expect(s.urgent, contains('Tomato'));
      expect(s.rescue(b), contains(r));
      s.addMissing(r);
      expect(s.shopping, contains('Egg'));
      expect(s.shopping, isNot(contains('Tomato')));
      s.bought.add('Egg');
      s.notes[r.id] = 'Bakır tava';
      s.albums['Hafta sonu'] = {r.id};
      s.markTried(r);
      await s.flush();
      final restored = AppStore(prefs);
      expect(restored.bought, contains('Egg'));
      expect(restored.notes[r.id], 'Bakır tava');
      expect(restored.albums['Hafta sonu'], contains(r.id));
      expect(restored.journal[AppStore.day(today)], contains(r.id));
      expect(restored.urgent, s.urgent);
    },
  );
  test('Two independent timers restore, pause and report expiration', () async {
    final bank = s.clocks;
    bank.toggle('a', bank.get('a', 'Çorba', 2));
    bank.toggle('b', bank.get('b', 'Pilav', 4));
    bank.toggle('b', bank.entries['b']!);
    bank.adjust('b', bank.entries['b']!, 60);
    expect(bank.entries['b']!.remaining, 300);
    final loaded = KitchenClocks(prefs);
    expect(loaded.entries['a']!.running, isTrue);
    expect(loaded.entries['b']!.running, isFalse);
    loaded.entries['a']!.end = 1;
    loaded.refresh();
    expect(loaded.entries['a']!.remaining, 0);
    bank.dispose();
    loaded.dispose();
  });
  testWidgets('Turn the cookbook, bookmark and save a recipe note', (t) async {
    await load(t, kabuk(TarifApp(book: b, store: s)));
    await t.tap(find.text('Tarifler').last);
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Kitabı aç'));
    await t.pumpAndSettle();
    await t.drag(find.byType(PageView), const Offset(-280, 0));
    await t.pumpAndSettle();
    await Scrollable.ensureVisible(
      t.element(find.bySemanticsLabel('Sayfa ayracı').first),
      alignment: .5,
    );
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Sayfa ayracı').first);
    await t.pumpAndSettle();
    expect(s.favorites, contains(b.recipes[1].id));
    await Scrollable.ensureVisible(
      t.element(find.text('Not al').first),
      alignment: .5,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Not al').first);
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextFormField), 'Notum');
    await t.enterText(find.byType(TextField).last, 'Misafir');
    await t.tap(find.text('Deftere kaydet'));
    await t.pumpAndSettle();
    expect(s.notes[b.recipes[1].id], 'Notum');
    expect(s.albums['Misafir'], contains(b.recipes[1].id));
  });
  testWidgets('Cinematic mode changes steps and returns to the same step', (
    t,
  ) async {
    final r = b.get('pankek');
    await load(t, MaterialApp(home: Cooking(b, s, r)));
    await t.tap(find.byTooltip('Tam ekran'));
    await t.pumpAndSettle();
    await t.tap(find.text('Sonraki adım'));
    await t.pumpAndSettle();
    expect(find.text(r.steps[1].title), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Tam ekrandan çık'));
    await t.pumpAndSettle();
    expect(find.text('Adım 2 / 3'), findsOneWidget);
    expect(s.sessions[r.id]['step'], 1);
  });
  testWidgets('Shopping and calendar support narrow screens', (t) async {
    final r = b.get('humus');
    s.addMissing(r);
    s.markTried(r);
    await load(t, MaterialApp(home: Shopping(b, s)), width: 320);
    await t.tap(find.text('Tahin'));
    await t.pumpAndSettle();
    expect(s.bought, contains('Tahini'));
    await t.pumpWidget(MaterialApp(home: Notebook(b, s)));
    await t.pumpAndSettle();
    expect(find.text(r.name), findsOneWidget);
  });
  testWidgets('Dark palette and island can manage a running clock', (t) async {
    MFColors.dark = true;
    addTearDown(() => MFColors.dark = false);
    final bank = s.clocks;
    bank.toggle('a', bank.get('a', 'Test saati', 2));
    await load(t, kabuk(TarifApp(book: b, store: s)));
    expect(Theme.of(t.element(find.byType(Home))).brightness, Brightness.dark);
    await t.tap(find.text('× 1'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    await t.tap(find.text('+ 5 dakikalık sayaç'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(bank.entries.length, 2);
    await t.tap(find.bySemanticsLabel('Sayacı kapat').first);
    await t.pump();
    await t.pump(const Duration(milliseconds: 500));
    expect(bank.entries.length, 1);
    await t.pumpWidget(const SizedBox.shrink());
    bank.dispose();
  });

  testWidgets(
    'Recognized Turkish commands control steps and clocks without touching buttons',
    (t) async {
      final r = b.get('menemen');
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      DeviceInput.install();
      messenger.setMockMethodCallHandler(
        DeviceInput.bridge,
        (call) async => null,
      );
      addTearDown(
        () => messenger.setMockMethodCallHandler(DeviceInput.bridge, null),
      );
      await load(t, MaterialApp(home: Cooking(b, s, r)));
      await t.tap(find.byTooltip('Sesli pişirme'));
      await t.pumpAndSettle();
      await t.tap(find.text('Dinlemeyi başlat'));
      await t.pumpAndSettle();
      Future<void> speak(String text) async {
        await messenger.handlePlatformMessage(
          DeviceInput.bridge.name,
          const StandardMethodCodec().encodeMethodCall(
            MethodCall('voice', text),
          ),
          (_) {},
        );
        if (text == 'Süreyi başlat') {
          await t.pump();
          await t.pump(const Duration(milliseconds: 450));
          expect(find.byType(Oven), findsOneWidget);
        } else {
          await t.pumpAndSettle();
        }
      }

      await speak('İleri');
      expect(find.text('Adım 2 / 3'), findsOneWidget);
      await speak('Süreyi başlat');
      expect(s.clocks.entries['menemen-1']!.running, isTrue);
      await speak('Duraklat');
      expect(s.clocks.entries['menemen-1']!.running, isFalse);
      await speak('Geri');
      expect(find.text('Adım 1 / 3'), findsOneWidget);
      await speak('Dinlemeyi kapat');
      expect(DeviceInput.voice, isNull);
    },
  );
  testWidgets('Shake advances the menu only when enabled', (t) async {
    await load(t, kabuk(TarifApp(book: b, store: s)));
    expect(find.text('01   /   48'), findsOneWidget);
    s.shake = false;
    DeviceInput.shake!();
    await t.pumpAndSettle();
    expect(find.text('01   /   48'), findsOneWidget);
    s.shake = true;
    DeviceInput.shake!();
    await t.pumpAndSettle();
    expect(find.text('01   /   48'), findsNothing);
  });
}

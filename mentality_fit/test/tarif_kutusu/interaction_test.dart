import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart';
import 'package:mentality_fit/tarif_kutusu/store.dart';
import 'package:mentality_fit/tarif_kutusu/models.dart';

import 'kabuk.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Book book;
  late AppStore s;
  setUp(() async {
    SharedPreferences.setMockInitialValues({'tarifkutusu.welcome': true});
    book = await Book.load();
    s = AppStore(await SharedPreferences.getInstance());
  });
  Future<void> load(
    WidgetTester t, {
    double width = 390,
    double scale = 1,
  }) async {
    t.view.physicalSize = Size(width, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(kabuk(TarifApp(book: book, store: s)));
    await t.pumpAndSettle();
  }

  testWidgets(
    'Platter can reverse while settling and opens the dish on screen',
    (t) async {
      await load(t);
      final dial = find.byKey(const ValueKey('platter'));
      await t.timedDrag(
        dial,
        const Offset(-205, 0),
        const Duration(milliseconds: 650),
      );
      await t.pump(const Duration(milliseconds: 85));
      await t.timedDrag(
        dial,
        const Offset(200, 0),
        const Duration(milliseconds: 420),
      );
      await t.pumpAndSettle();
      final title = t
          .widgetList<Text>(find.byType(Text))
          .map((w) => w.data)
          .firstWhere((v) => book.recipes.any((r) => r.name == v));
      await t.tap(dial);
      await t.pumpAndSettle();
      expect(find.text(title!), findsOneWidget);
      expect(find.text('Pişirmeye başla'), findsOneWidget);
    },
  );
  testWidgets('Filter sheet follows drag and dismisses on a quick flick', (
    t,
  ) async {
    await load(t);
    await t.tap(find.bySemanticsLabel('Filtreler'));
    await t.pump();
    await t.pump(const Duration(milliseconds: 190));
    final title = find.text('Tarifleri süz');
    final pos = t.getTopLeft(title);
    final hand = await t.startGesture(Offset(160, pos.dy - 25));
    await hand.moveBy(const Offset(0, 33));
    await t.pump();
    await hand.moveBy(const Offset(0, 56));
    await t.pump();
    expect(t.getTopLeft(title).dy, greaterThan(pos.dy + 40));
    await hand.moveBy(const Offset(0, -45));
    await hand.up();
    await t.pumpAndSettle();
    expect(title, findsOneWidget);
    await t.flingFrom(
      Offset(150, t.getTopLeft(title).dy - 23),
      const Offset(0, 220),
      1250,
    );
    await t.pumpAndSettle();
    expect(title, findsNothing);
  });
  testWidgets(
    'Rotating the timer clockwise adds time, reset restores the recipe duration',
    (t) async {
      await t.pumpWidget(
        const MaterialApp(home: Scaffold(body: StepTimer(minutes: 5))),
      );
      final center = t.getCenter(find.byKey(const ValueKey('timer-knob')));
      final hand = await t.startGesture(center + const Offset(0, -36));
      await hand.moveBy(const Offset(24, 6));
      await t.pump();
      await hand.moveTo(center + const Offset(36, 4));
      await t.pump();
      await hand.up();
      await t.pumpAndSettle();
      expect(find.text('05:00'), findsNothing);
      await t.tap(find.byTooltip('Zamanlayıcıyı sıfırla'));
      await t.pumpAndSettle();
      expect(find.text('05:00'), findsOneWidget);
    },
  );
  testWidgets(
    'Narrow phone with enlarged text supports tabs, scale and pantry',
    (t) async {
      await load(t, width: 320, scale: 1.3);
      for (final label in ['Tarifler', 'Mutfağım', 'Karşılaştır', 'Keşfet']) {
        await t.tap(find.text(label).last);
        await t.pumpAndSettle();
      }
    },
  );

  testWidgets('Ruler scrubs both ways and stops at the serving limits', (
    t,
  ) async {
    int n = 3;
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: StatefulBuilder(
            builder: (context, set) => Quantity(
              label: 'Porsiyon',
              value: n,
              min: 1,
              max: 24,
              step: 1,
              onChange: (value) => set(() => n = value),
            ),
          ),
        ),
      ),
    );
    final ruler = find.byKey(const ValueKey('ruler-Porsiyon'));
    await t.drag(ruler, const Offset(-70, 0));
    await t.pumpAndSettle();
    expect(n, 8);
    await t.drag(ruler, const Offset(190, 0));
    await t.pumpAndSettle();
    expect(n, 1);
  });

  testWidgets('Reduced motion keeps dial and filter controls usable', (
    t,
  ) async {
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    await load(t);
    final dial = find.byKey(const ValueKey('platter'));
    expect(still(t.element(dial)), isTrue);
    await t.timedDrag(
      dial,
      const Offset(-202, 0),
      const Duration(milliseconds: 800),
    );
    await t.pump();
    expect(
      find.text(menuFor(book, s, DateTime.now().hour)[1].name),
      // Kahvaltı saatinde aynı tarif alttaki listede de görünür.
      findsAtLeastNWidgets(1),
    );
    await t.tap(find.bySemanticsLabel('Filtreler'));
    await t.pumpAndSettle();
    expect(find.text('Tarifleri süz'), findsOneWidget);
    await t.tap(find.byTooltip('Kapat'));
    await t.pumpAndSettle();
    expect(find.text('Tarifleri süz'), findsNothing);
  });
  testWidgets('A long press moves a pantry ingredient into the tray', (
    t,
  ) async {
    await load(t);
    await t.tap(find.text('Mutfağım').last);
    await t.pumpAndSettle();
    final start = t.getCenter(find.text('Patlıcan'));
    final tray = t.getCenter(find.byType(DragTarget<String>));
    final drag = await t.startGesture(start);
    await t.pump(const Duration(milliseconds: 650));
    await drag.moveTo(tray);
    await t.pump();
    await drag.up();
    await t.pumpAndSettle();
    expect(s.pantry, contains('Eggplant'));
    await t.tap(find.bySemanticsLabel('Patlıcan çıkar'));
    await t.pumpAndSettle();
    expect(s.pantry, isEmpty);
  });
}

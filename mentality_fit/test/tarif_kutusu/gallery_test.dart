import 'dart:ui' as ui;

import 'package:flutter/services.dart';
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
    SharedPreferences.setMockInitialValues({});
    b = await Book.load();
    s = AppStore(await SharedPreferences.getInstance());
  });
  test(
    'Decode every distinct photo and check all credits per recipe',
    () async {
      final files = <String>{};
      expect(b.recipes.where((r) => r.origin != null).length, 24);
      for (final r in b.recipes) {
        final credits = [for (final e in r.gallery) e.pic.credit];
        expect(credits.length, inInclusiveRange(5, 8));
        expect(r.video['url'], startsWith('https://www.youtube.com/watch?v='));
        files.addAll(r.gallery.map((e) => e.pic.asset));
        expect(
          credits.map((m) => m['sha256']).toSet(),
          hasLength(r.gallery.length),
          reason: r.id,
        );
        for (final m in credits) {
          expect(m['artist'], isNotEmpty);
          expect(m['source'], startsWith('https://commons.wikimedia.org/'));
          expect(m['link'], isNotEmpty);
        }
        files.add('food_${r.id}');
        for (final step in r.steps) {
          expect(step.kind, isNotEmpty);
          expect(step.caption, isNotEmpty);
          expect(step.photo, startsWith('process_'));
          files.add(step.photo);
        }
      }
      expect(files.length, 233);
      for (final name in files) {
        final data = await rootBundle.load('assets/tarif_kutusu/images/$name.jpg');
        final codec = await ui.instantiateImageCodec(
          data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
        );
        final image = (await codec.getNextFrame()).image;
        expect(image.width, greaterThan(0), reason: name);
        image.dispose();
        codec.dispose();
      }
    },
    timeout: const Timeout(Duration(minutes: 2)),
  );
  Future<void> phone(WidgetTester t, {double scale = 1}) async {
    s = AppStore(s.prefs)..introduced = s.introduced;
    t.view.physicalSize = const Size(320, 640);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = scale;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await t.pumpWidget(kabuk(TarifApp(book: b, store: s)));
    await t.pumpAndSettle();
  }

  testWidgets(
    'First launch, back, preview, save theme and customize suggestions',
    (t) async {
      await phone(t);
      Future<void> tap(String label) async {
        final f = find.text(label);
        await t.ensureVisible(f);
        await t.pumpAndSettle();
        await t.tap(f);
        await t.pumpAndSettle();
      }

      await tap('Koyu');
      await tap('Devam et');
      await t.binding.handlePopRoute();
      await t.pumpAndSettle();
      expect(find.text('Sofranı kur.'), findsOneWidget);
      await tap('Devam et');
      await tap('Devam et');
      await tap('Makarna');
      await tap('30 dk altı');
      await tap('Vejetaryen');
      await t.drag(find.byType(ListView).first, const Offset(0, 480));
      await t.pumpAndSettle();
      expect(find.text('1 tarif uygun'), findsOneWidget);
      await tap('Devam et');
      await tap('Keşfetmeye başla');
      await t.pumpAndSettle();
      final saved = AppStore(s.prefs);
      expect(
        saved.introduced && saved.dark && saved.quick && saved.vegetarian,
        isTrue,
      );
      expect(menuFor(b, saved, 8).first.id, 'spagetti');
      expect(find.byType(Welcome), findsNothing);
    },
  );
  testWidgets(
    'Large text on narrow phone and skip without changing preferences',
    (t) async {
      await phone(t, scale: 1.5);
      await t.scrollUntilVisible(
        find.text('Koyu'),
        90,
        scrollable: find.byType(Scrollable).first,
      );
      await t.pumpAndSettle();
      await t.tap(find.text('Koyu'));
      await t.pumpAndSettle();
      await t.tap(find.text('Devam et'));
      await t.pumpAndSettle();
      await t.drag(find.byType(ListView).first, const Offset(0, -360));
      await t.pumpAndSettle();
      await t.tap(find.text('Atla'));
      await t.pumpAndSettle();
      expect(s.dark, isFalse);
      expect(s.introduced, isTrue);
      expect(find.byType(Home), findsOneWidget);
      expect(t.takeException(), isNull);
    },
  );
  testWidgets('Album: swipe and tap every step, close and return to recipe', (
    t,
  ) async {
    s.introduced = true;
    await phone(t);
    await t.ensureVisible(find.byType(Platter));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const ValueKey('platter')));
    await t.pumpAndSettle();
    final count = t.widget<Detail>(find.byType(Detail)).r.gallery.length;
    await t.tap(find.text('$count fotoğraf'));
    await t.pumpAndSettle();
    for (int i = 1; i < count; i++) {
      await t.fling(find.byType(PageView).last, const Offset(-220, 0), 500);
      await t.pumpAndSettle();
      expect(find.text('${i + 1} / $count'), findsOneWidget);
    }
    await t.ensureVisible(find.bySemanticsLabel('Sunum'));
    await t.pumpAndSettle();
    await t.tap(find.bySemanticsLabel('Sunum'));
    await t.pumpAndSettle();
    expect(find.text('1 / $count'), findsOneWidget);
    await t.tap(find.bySemanticsLabel('Albümü kapat'));
    await t.pumpAndSettle();
    expect(find.byType(Detail), findsOneWidget);
  });
  testWidgets('Filter shelves, search and select inventory on a narrow phone', (
    t,
  ) async {
    s.introduced = true;
    await phone(t);
    await t.tap(find.text('Mutfağım').last);
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Meyve'));
    await t.pumpAndSettle();
    await t.tap(find.text('Meyve'));
    await t.pumpAndSettle();
    expect(find.text('Muz'), findsWidgets);
    await t.enterText(find.byType(TextField).last, 'brokoli');
    await t.pumpAndSettle();
    await t.ensureVisible(find.text('Brokoli').last);
    await t.pumpAndSettle();
    await t.tap(find.text('Brokoli').last);
    await t.pumpAndSettle();
    expect(s.pantry, contains('Broccoli'));
    await t.ensureVisible(find.byTooltip('Aramayı temizle'));
    await t.pumpAndSettle();
    await t.tap(find.byTooltip('Aramayı temizle'));
    await t.pumpAndSettle();
    expect(find.text('Patlıcan'), findsWidgets);
  });
  testWidgets('Direct video button sends only the selected video URL', (
    t,
  ) async {
    const channel = MethodChannel('tarifkutusu/screen');
    final messenger = t.binding.defaultBinaryMessenger;
    MethodCall? called;
    messenger.setMockMethodCallHandler(channel, (call) async {
      called = call;
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final r = b.get('baklava');
    await t.pumpWidget(MaterialApp(home: Detail(b, s, r, null)));
    await t.pumpAndSettle();
    await t.scrollUntilVisible(
      find.text('Yapım videosunu izle'),
      130,
      scrollable: find.byType(Scrollable).first,
    );
    await t.pumpAndSettle();
    await t.tap(find.text('Yapım videosunu izle'));
    await t.pumpAndSettle();
    expect(called?.method, 'recipeVideo');
    expect(called?.arguments, r.video['url']);
    expect(b.recipes.map((r) => r.video['url']).toSet().length, 48);
  });
  testWidgets('Every shelf icon renders, including all 88 new items', (
    t,
  ) async {
    final keys = b.foods.keys.where((e) => e != 'Water');
    expect(keys, hasLength(166));
    expect(keys.where((e) => b.foods[e]['pantryOnly'] == true), hasLength(88));
    for (final f in keys) {
      expect(b.foods[f]['shelf'], isNotEmpty);
    }
    await t.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: SingleChildScrollView(
            child: Wrap(children: [for (final f in keys) glyph(f)]),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}

import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/rep_counter.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/spor_seti/spor_seti_ekrani.dart';
import 'package:mentality_fit/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late Directory dir;
  setUpAll(loadExerciseCatalog);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('mf');
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('mentality_fit/storage'), (_) async => dir.path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  test('telefonun yönü kamera sayacının istediği yönle aynı', () {
    for (final t in telefonYerleri) {
      expect(t.yukseklik, inInclusiveRange(0, 1));
      expect(t.neden.contains('yandan'), 
          !trackSpecs[t.hareket]!.setup.contains(RegExp('[Kk]arşı')), reason: t.hareket);
    }
  });

  for (final olcek in [1.0, 1.3]) {
    testWidgets('dar ekranda taşmaz, hareket seçilir, satın alma kapalı (yazı $olcek)',
        (t) async {
      t.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = AppStore();
      await t.runAsync(s.load);
      await t.pumpWidget(StoreScope(
          store: s,
          child: MaterialApp(
              theme: buildTheme(),
              builder: (c, w) => MediaQuery(
                  data: MediaQuery.of(c).copyWith(
                      disableAnimations: true, textScaler: TextScaler.linear(olcek)),
                  child: w!),
              home: const SporSetiEkrani())));
      await t.pump();
      await t.ensureVisible(find.text(exerciseById('curl').name));
      await t.pump();
      await t.tap(find.text(exerciseById('curl').name));
      await t.pump();
      expect(find.textContaining('göğüs hizasına'), findsOneWidget);
      await t.scrollUntilVisible(find.text('Satın al'), 300,
          scrollable: find.byType(Scrollable).first);
      await t.pump();
      expect(t.widget<FilledButton>(find.byType(FilledButton)).onPressed, isNull);
      expect(t.takeException(), isNull);
    });
  }
}

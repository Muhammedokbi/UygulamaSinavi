import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/ornekler.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/data/topluluk.dart';
import 'package:mentality_fit/screens/media_list_tab.dart';
import 'package:mentality_fit/screens/ornek_ekranlari.dart';
import 'package:mentality_fit/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

Future<AppStore> _store() async {
  final s = AppStore();
  await s.load();
  await s.register('a@b.co', 'sifre123');
  await s.saveBody(const BodyProfile(
      name: 'Deneme',
      heightCm: 180,
      weightKg: 80,
      age: 30,
      sex: 'Erkek',
      goal: 'Yağ yakmak',
      trainsAtHome: true));
  return s;
}

Widget _app(AppStore s, Widget ekran, {double olcek = 1}) => StoreScope(
      store: s,
      child: MaterialApp(
        theme: buildTheme(),
        builder: (c, w) => MediaQuery(
            data: MediaQuery.of(c)
                .copyWith(disableAnimations: true, textScaler: TextScaler.linear(olcek)),
            child: w!),
        home: Scaffold(body: ekran),
      ),
    );

/// Biten animasyonların ardından gelen kareyi de çizdirir.
Future<void> bekle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.pump(const Duration(milliseconds: 250));
  }
}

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

  test('örneklerin kişileri, ülkeleri ve etiketleri tanımlı', () {
    for (final p in ornekPaylasimlar) {
      expect(ornekKisiler, contains(p.kisi));
      expect(['antrenman', 'yemek'], contains(p.post.tag));
      for (final (k, _) in p.yanitlar) {
        expect(ornekKisiler, contains(k));
      }
    }
    expect(ornekKisiler.keys, containsAll(ornekSohbetler.keys));
    for (final s in ornekSiralama) {
      expect(countries, contains(s.$1));
    }
  });

  test('örneklere yazılanlar hesapla saklanır, kendi paylaşımlarına karışmaz', () async {
    final s = await _store();
    await s.begenOrnek('p1');
    await s.yazOrnek('k:deniz', 'Selam');
    await s.setOrnekGoster(false);
    expect(s.posts, isEmpty);
    final t = AppStore();
    await t.load();
    expect(t.ornekBegeni, {'p1'});
    expect(t.ornekYazi['k:deniz']!.single.text, 'Selam');
    expect(t.ornekGoster, isFalse);
  });

  for (final olcek in [1.0, 1.3]) {
    testWidgets('dar ekranda akış, sıralama ve mesajlar taşmaz (yazı $olcek)', (t) async {
      t.view
        ..physicalSize = const Size(360, 740)
        ..devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final s = (await t.runAsync(_store))!;
      await t.pumpWidget(_app(s, const MediaListTab(active: true), olcek: olcek));
      await bekle(t);
      expect(find.text('Örnek'), findsWidgets);
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, -1500));
      await bekle(t);
      await t.drag(find.byType(CustomScrollView).first, const Offset(0, 300));
      await bekle(t);
      await t.tap(find.byTooltip('Sıralama'));
      await bekle(t);
      if (find.text('Vazgeç').evaluate().isNotEmpty) {
        await t.tap(find.text('Vazgeç'));
        await bekle(t);
      }
      expect(find.text('Bilgileri gör ve katıl'), findsOneWidget);
      expect(find.textContaining('Senin dışındaki satırlar örnektir', skipOffstage: false),
          findsOneWidget);
      await t.pumpWidget(_app(s, const MesajlarEkrani(), olcek: olcek));
      await bekle(t);
      expect(find.text('Ece'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets('örnekler gizlenince akıştan ve mesajlardan gider', (t) async {
    final s = (await t.runAsync(_store))!;
    await t.runAsync(() => s.setOrnekGoster(false));
    await t.pumpWidget(_app(s, const MediaListTab(active: true)));
    await bekle(t);
    expect(find.text('Örnek'), findsNothing);
    await t.pumpWidget(_app(s, const MesajlarEkrani()));
    await bekle(t);
    expect(find.text('Deniz'), findsNothing);
  });
}

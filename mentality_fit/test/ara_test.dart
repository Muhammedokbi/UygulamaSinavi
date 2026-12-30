import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/screens/haftalik_screen.dart';
import 'package:mentality_fit/screens/hareket_ara.dart';
import 'package:mentality_fit/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadExerciseCatalog);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mentality_fit/storage'), (_) async => null);
  });

  Future<AppStore> ac(WidgetTester t, Widget ev) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final s = AppStore();
    await t.runAsync(() async {
      await s.load();
      await s.continueAsGuest();
      await s.saveBody(const BodyProfile(
          name: 'Deneme', heightCm: 180, weightKg: 75, age: 25, sex: 'Erkek', goal: 'Kas kazanmak', trainsAtHome: true));
    });
    await t.pumpWidget(StoreScope(store: s, child: MaterialApp(theme: buildTheme(), home: ev)));
    await t.pump();
    return s;
  }

  testWidgets('Arama adla da tarifle de bulur, seçilen hareketi verir', (t) async {
    Exercise? secilen;
    await ac(
        t,
        Builder(
            builder: (c) => TextButton(
                onPressed: () async => secilen = await hareketAra(c), child: const Text('ara'))));
    await t.tap(find.text('ara'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('${exerciseCatalog.length} hareket'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'bara asılıp kendimi yukarı çekiyorum');
    await t.pump();
    expect(find.text('Anlattığına en yakın hareketler'), findsOneWidget);
    expect(find.text('Barfiks'), findsOneWidget);
    await t.enterText(find.byType(TextField), 'şınav');
    await t.pump();
    await t.tap(find.text('Şınav').first);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(secilen?.id, 'pushup');
  });

  testWidgets('Haftalık liste sayfası yedi günü gösterir', (t) async {
    final s = await ac(t, const HaftalikScreen());
    expect(t.takeException(), isNull);
    expect(s.haftalik, hasLength(7));
    expect(find.textContaining(', bugün'), findsWidgets);
  });
}

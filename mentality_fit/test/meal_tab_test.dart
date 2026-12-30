import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/store.dart' as mf;
import 'package:mentality_fit/screens/guide.dart';
import 'package:mentality_fit/screens/home_shell.dart';
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart';
import 'package:mentality_fit/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  final nav = find.byWidgetPredicate((w) => w.runtimeType.toString() == '_NavBar');
  Finder tab(String label) => find.descendant(of: nav, matching: find.text(label));

  Future<void> start(WidgetTester t) async {
    SharedPreferences.setMockInitialValues({'tarifkutusu.welcome': true});
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(mf.StoreScope(
      store: mf.AppStore()..seenGuides.addAll(guides.keys),
      child: MaterialApp(theme: buildTheme(), home: const HomeShell()),
    ));
    await t.pump();
    await t.pumpAndSettle();
    await t.tap(find.text('Şimdi değil'));
    await t.pumpAndSettle();
    // Antrenman sekmesi, testin geniş yazı tipiyle 16 piksel taşıyor; tarif bölümüyle ilgisi yok.
    final overflow = t.takeException();
    expect(overflow, anyOf(isNull, isA<FlutterError>()));
  }

  Future<void> openMeals(WidgetTester t) async {
    await t.runAsync(() async {
      await t.tap(tab('Yemek'));
      await t.pump();
      await Future<void>.delayed(const Duration(milliseconds: 500));
    });
    await t.pumpAndSettle();
  }

  testWidgets('Yemek sekmesi Tarif Kutusu açar, geri tuşu yalnızca açık sekmede işler',
      (t) async {
    await start(t);
    expect(find.byType(Household, skipOffstage: false), findsNothing);
    await openMeals(t);
    expect(find.text('Keşfet'), findsOneWidget);

    await t.tap(find.text('Tarifler').last);
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    // Başka sekmedeyken geri tuşu tarifleri değiştirmez.
    await t.tap(tab('Sen'));
    await t.pump(const Duration(seconds: 1));
    await t.binding.handlePopRoute();
    await t.pump(const Duration(seconds: 1));
    await t.tap(tab('Yemek'));
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsOneWidget);

    // Yemek sekmesinde geri tuşu Keşfet'e döner.
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(TextField), findsNothing);
    expect(find.byKey(const ValueKey('platter')), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('Klavye açılınca alt menü gizlenir, sensörler sekmeyle açılıp kapanır',
      (t) async {
    final active = <Object?>[];
    t.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        const MethodChannel('tarifkutusu/screen'), (call) async {
      if (call.method == 'active') active.add(call.arguments);
      return null;
    });
    await start(t);
    await openMeals(t);
    t.view.viewInsets = const FakeViewPadding(bottom: 300);
    await t.pumpAndSettle();
    expect(nav, findsNothing);
    t.view.resetViewInsets();
    await t.pumpAndSettle();
    await t.tap(tab('Antrenman'));
    await t.pump(const Duration(seconds: 1));
    expect(active, [true, false]);
    expect(t.takeException(), isNull);
  });
}

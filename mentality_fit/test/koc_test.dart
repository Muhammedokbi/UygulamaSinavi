import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/sohbet.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/koc/bilgiler.dart';
import 'package:mentality_fit/koc/motor.dart';
import 'package:mentality_fit/screens/coach_tab.dart';
import 'package:mentality_fit/theme.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Model yerine hazır metin yazan motor.
class _SahteMotor extends KocMotoru {
  ModelDurumu verilen;
  String? yonerge;
  _SahteMotor(this.verilen);
  @override
  Future<void> yenile() async {
    durum = verilen;
    notifyListeners();
  }

  @override
  Stream<String> sor(String y, List<KocMesaji> gecmis) async* {
    yonerge = y;
    yield 'Mercimek';
    yield 'Mercimek köftesi yakışır.';
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  setUpAll(loadExerciseCatalog);
  setUp(() {
    SharedPreferences.setMockInitialValues({
      'tarifkutusu.v1': '{"favorites":["menemen"]}',
    });
    messenger.setMockMethodCallHandler(
        const MethodChannel('mentality_fit/storage'), (_) async => null);
  });

  Future<AppStore> kisi() async {
    final s = AppStore();
    await s.load();
    await s.continueAsGuest();
    await s.saveBody(const BodyProfile(
        name: 'Deneme Sporcu',
        heightCm: 180,
        weightKg: 80,
        age: 30,
        sex: 'Erkek',
        goal: 'Yağ yakmak',
        trainsAtHome: true));
    await s.addMeal(MealEntry('Bezelye çorbası', 153, 6, DateTime.now()));
    await s.addPost(text: 'Bacak günü bitti');
    return s;
  }

  test('Koç kişinin bütün kayıtlarını bilir', () async {
    final s = await kisi();
    await s.setCoachNote('Fıstığa alerjim var');
    final b = await KocBilgisi.topla(s);
    expect(b['Ad'], 'Deneme Sporcu');
    expect(b['Boy'], '180 cm');
    expect(b['Kilo'], '80 kg');
    expect(b['En çok yediği'], 'Bezelye çorbası (1 kez)');
    expect(b['Son paylaşımları'], contains('Bacak günü bitti'));
    expect(b['Favori tarifleri'], matches(RegExp(r'^Menemen \(\d+ kcal, \d+ g protein\)$')));
    expect(b['Hedefine uygun tarifler'], contains('kcal'));
    expect(b.yonerge, contains('Fıstığa alerjim var'));
    // Bağlam sınırını (2560 parça) aşmayacak boyda kalmalı.
    expect(b.yonerge.length, lessThan(3500));
  });

  test('Hazır cevaplar kayıtlara dayanır', () async {
    final b = await KocBilgisi.topla(await kisi());
    expect(hazirCevap('Adım ne, kilom kaç?', b), allOf(contains('Deneme Sporcu'), contains('80 kg')));
    expect(hazirCevap('En sevdiğim yemek ne?', b), contains('Menemen'));
    expect(hazirCevap('Bugün ne yesem hedefime uyar?', b), contains('Hedefine uygun tarifler'));
    expect(hazirCevap('Bugün ne çalışayım?', b), contains('set'));
    expect(hazirCevap('Dizim ağrıyor', b), contains('doktor'));
    expect(hazirCevap('Kaç bardak su içtim?', b), contains('hedef'));
    expect(hazirCevap('Hava nasıl?', b), contains('hazır cevabım yok'));
  });

  test('Kendisi hakkında söyledikleri akılda tutulur, sorular tutulmaz', () {
    expect(aklindaTut('En sevdiğim yemek mantı'), isTrue);
    expect(aklindaTut('Fıstığa alerjim var'), isTrue);
    expect(aklindaTut('En sevdiğim yemek ne?'), isFalse);
    expect(aklindaTut('en sevdiğim yemek nedir'), isFalse);
    expect(aklindaTut('Bugün koştum'), isFalse);
  });

  test('Sohbet ve notlar hesaba özel, modele giden geçmiş soruyla başlar', () async {
    final s = await kisi();
    await s.addChat(const KocMesaji('Merhaba', benden: true));
    await s.setCoachNote('Sütü sevmem');
    await s.signOut();
    expect(s.chat, isEmpty);
    expect(s.coachNote, '');
    await s.continueAsGuest();
    expect(s.chat.single.metin, 'Merhaba');
    expect(s.coachNote, 'Sütü sevmem');
    final g = [for (var i = 0; i < 8; i++) KocMesaji('$i', benden: i.isEven)];
    expect(sonMesajlar(g).map((m) => m.metin), ['4', '5', '6', '7']);
  });

  Future<void> ac(WidgetTester t, AppStore s, KocMotoru m) async {
    t.view.physicalSize = const Size(412, 892);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(StoreScope(
        store: s,
        child: MaterialApp(
            theme: buildTheme(), home: Scaffold(body: CoachTab(active: true, motor: m)))));
    await t.pumpAndSettle();
  }

  testWidgets('Bilge hazırsa kayıtlarla sorulur ve cevabı yapay zeka diye yazar', (t) async {
    final s = (await t.runAsync(kisi))!;
    final m = _SahteMotor(ModelDurumu.hazir);
    await ac(t, s, m);
    expect(find.text('İndir'), findsNothing);
    await t.enterText(find.byType(TextField), 'Ne yesem?');
    await t.runAsync(() async {
      await t.tap(find.byTooltip('Gönder'));
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await t.pumpAndSettle();
    expect(m.yonerge, contains('Deneme Sporcu'));
    expect(find.text('Mercimek köftesi yakışır.'), findsOneWidget);
    expect(find.text('Yapay zeka yazdı, yanlış olabilir'), findsOneWidget);
    expect(find.text('Bilge ile geliştirilmiştir · Lisans'), findsOneWidget);
  });

  testWidgets('Bilge yokken indirme kartı ve hazır cevap', (t) async {
    final s = (await t.runAsync(kisi))!;
    await ac(t, s, _SahteMotor(ModelDurumu.yok));
    expect(find.text('İndir'), findsOneWidget);
    await t.runAsync(() async {
      await t.tap(find.text('En sevdiğim yemek ne?'));
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await t.pumpAndSettle();
    expect(find.textContaining('Menemen'), findsOneWidget);
    expect(find.text('Kayıtlarından hazır cevap'), findsOneWidget);
  });

  testWidgets('Ağrı söylenince öneri düğmeleri gelir ve liste değişir', (t) async {
    final s = (await t.runAsync(kisi))!;
    final motor = _SahteMotor(ModelDurumu.hazir);
    await ac(t, s, motor);
    await t.runAsync(() async {
      await t.enterText(find.byType(TextField), 'Dizim ağrıyor');
      await t.testTextInput.receiveAction(TextInputAction.send);
      await Future<void>.delayed(const Duration(milliseconds: 600));
    });
    await t.pumpAndSettle();
    expect(find.textContaining('bugün şunları yapma'), findsOneWidget);
    expect(find.textContaining('Bence bunu yap'), findsWidgets);
    // Sağlık cevabı yapay zekaya bırakılmaz.
    expect(motor.yonerge, isNull);
    expect(s.agrilar, {'diz'});
  });
}

import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/data/topluluk.dart';
import 'package:mentality_fit/kamera/besin.dart';
import 'package:mentality_fit/kamera/fis.dart';
import 'package:mentality_fit/kamera/tabak_ekrani.dart';
import 'package:mentality_fit/kamera/urun.dart';
import 'package:mentality_fit/koc/bilgiler.dart';
import 'package:mentality_fit/kopru/mutfak.dart';
import 'package:mentality_fit/tarif_kutusu/models.dart' show Book;
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart' show Household;
import 'package:shared_preferences/shared_preferences.dart';

const _tanima = MethodChannel('mentality_fit/tanima');

void main() {
  final messenger = TestWidgetsFlutterBinding.ensureInitialized().defaultBinaryMessenger;
  late Mutfak m;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    final s = AppStore();
    await s.continueAsGuest();
    m = await Mutfak.ac(s);
  });

  test('Ürün adından dolap malzemesi: takma ad, uzun ad önce, dolapta yeri olmayan', () {
    String? ad(String s) => switch (m.bulucu.bul(s)) { null => null, final f => m.book.label(f) };
    expect(m.bulucu.bul('PINAR SUT 1L'), 'Milk');
    expect(m.bulucu.bul('YUMURTA 15LI'), 'Egg');
    expect(m.bulucu.bul('SALKIM DOMATES'), 'Tomato');
    expect(m.bulucu.bul('DOMATES SALCASI 830G'), 'Paste');
    expect(m.bulucu.bul('Karpuz'), 'Watermelon');
    expect(ad('ÇİKOLATALI SÜT'), isNull);
    expect(ad('DAMLA SU 5L'), isNull);
    expect(ad('BULASIK DETERJANI'), isNull);
    // Her malzeme kendi adıyla bulunur ("Su" dışında).
    final kacan = [
      for (final f in m.book.foods.keys)
        if (f != 'Water' && m.bulucu.bul(m.book.label(f)) == null) m.book.label(f)
    ];
    expect(kacan, isEmpty);
    expect(m.bulucu.hepsi('TAM YAĞLI\nSÜT\nKaşar peyniri').toSet(), containsAll({'Milk', 'Kashar'}));
  });

  test('Fiş: ürünler, alt satıra düşen fiyat, indirim, toplam, tarih ve market', () {
    final f = fisOku('''
BİM BİRLEŞİK MAĞAZALAR A.Ş.
TARİH: 05.11.2026 SAAT: 18:42
SUT 1L TAM YAGLI %1 *42,50
2 AD x 12,50
EKMEK 250G %1 25,00
0,512 KG X 89,90
DOMATES SALKIM
0,512 KG x 89,90 46,03
İNDİRİM -5,00
KDV TOPLAM 1,10
BULASIK DETERJANI %20 1.189,90
TOPLAM *1.298,43
KREDI KARTI 1.298,43
''', m.bulucu.bul);
    expect(f.market, 'BİM');
    expect(f.tarih, DateTime(2026, 11, 5));
    expect(f.toplam, 129843);
    expect([for (final s in f.satirlar) (s.ad, s.tutar, s.malzeme)], [
      ('SUT 1L TAM YAGLI', 4250, 'Milk'),
      ('EKMEK 250G', 2500, 'Bread'),
      ('DOMATES SALKIM', 4603, 'Tomato'),
      ('BULASIK DETERJANI', 118990, null),
    ]);
    expect(tl(129843), '1.298,43 TL');
    expect(fisOku('merhaba', m.bulucu.bul).satirlar, isEmpty);
  });

  test('Barkod ve karekod: denetim hanesi, GS1, bağlantı ve yazı', () {
    expect(gtinGecerli('8690504026236'), isFalse);
    expect(gtinGecerli('4006381333931'), isTrue);
    expect((Kod.oku('4006381333931') as UrunKodu).gtin, '4006381333931');
    expect((Kod.oku('\x1d010400638133393121ABC') as UrunKodu).gtin, '4006381333931');
    expect((Kod.oku('https://id.gs1.org/01/04006381333931/10/A') as UrunKodu).gtin, '4006381333931');
    expect((Kod.oku('https://ornek.com/menu') as YaziKodu).baglanti!.host, 'ornek.com');
    expect((Kod.oku('javascript:alert(1)') as YaziKodu).baglanti, isNull);
    expect((Kod.oku('4006381333932') as YaziKodu).baglanti, isNull);
  });

  test('Ürün arama: değerler, kJ, yanlış kayıt, bulunamadı, hata', () async {
    Future<BulunanUrun?> ara(Object? j, [int kod = 200]) => urunAra('4006381333931',
        istemci: MockClient((r) async {
      expect(r.url.toString(), startsWith('https://world.openfoodfacts.org/api/v2/product/4006381333931'));
      return http.Response.bytes(utf8.encode(jsonEncode(j)), kod);
    }));
    final u = await ara({
      'product': {
        'product_name': 'Süt', 'brands': 'Pınar,X', 'quantity': '1 L', 'serving_quantity': '200',
        'nutriments': {'energy_100g': 251, 'proteins_100g': '3.1', 'fat_100g': 3}
      }
    });
    expect((u!.ad, u.besin!.kcal.round(), u.besin!.protein, u.besin!.porsiyon, u.besin!.sivi),
        ('Pınar Süt', 60, 3.1, 200, true));
    final yanlis = await ara({
      'product': {'product_name': 'A', 'nutriments': {'energy-kcal_100g': 5000}}
    });
    expect((yanlis!.ad, yanlis.besin), ('A', null));
    expect(await ara({'status': 0}), isNull);
    expect(await ara({}, 404), isNull);
    await expectLater(ara({}, 500), throwsA(isA<http.ClientException>()));
  });

  test('Tabak: sınıf pikselleri yiyecek ve grama çevrilir, boş tabak boş döner', () {
    expect((tabakSiniflari.length, turkYemekleri.length), (103, 25));
    final px = List.filled(104, 0)..[0] = 128 * 128;
    expect(tabaktan(px), isEmpty);
    px
      ..[0] = 8000
      ..[66] = 5000
      ..[48] = 3000
      ..[80] = 384;
    final p = tabaktan(px);
    expect(p.length, greaterThanOrEqualTo(2));
    expect(p.fold(0, (t, x) => t + x.gram), inInclusiveRange(80, 710));
    expect(p.first.besin.ad, tabakSiniflari[66].ad);
    expect(raftan(px).first, tabakSiniflari[66].ad);
  });

  test('Dolap: kapalıyken kaydedilir, tarif çıkar, koç bilir; fişler hesaba özel kalır', () async {
    final s = AppStore();
    await s.continueAsGuest();
    m = await Mutfak.ac(s);
    await m.koy({'Egg', 'Tomato', 'Pepper', 'Onion'});
    expect(await m.dolap(), {'Egg', 'Tomato', 'Pepper', 'Onion'});
    expect(await m.tarifler(), isNotEmpty);
    await s.addAlisveris(Alisveris(DateTime.now(), 'BİM', 12550, const [('Süt', 4250)]));
    expect(s.buAyMarket, 12550);
    final b = await KocBilgisi.topla(s);
    expect(b['Dolabındakiler'], contains('Domates'));
    expect(hazirCevap('Dolabımdakilerle ne yapabilirim?', b), contains('Domates'));
    expect(hazirCevap('Bu ay markete ne harcadım?', b), contains('125,50 TL'));
    expect(hazirCevap('Fıstık yiyebilir miyim?', b), isNot(contains('125,50')));
    final a = Alisveris.fromJson(
        jsonDecode(jsonEncode(s.alisverisler.single.toJson())) as Map<String, dynamic>);
    expect((a.market, a.toplam, a.urunler.single), ('BİM', 12550, ('Süt', 4250)));
  });

  testWidgets('Dolap: Yemek bölümü açıkken ekrandaki defter değişir ve üstüne yazılmaz', (t) async {
    final s = AppStore();
    await s.continueAsGuest();
    late Mutfak m;
    late Book book;
    late SharedPreferences prefs;
    await t.runAsync(() async {
      m = await Mutfak.ac(s);
      book = m.book;
      prefs = await SharedPreferences.getInstance();
    });
    await t.pumpWidget(MaterialApp(home: Household(book, prefs)));
    await t.pump(const Duration(seconds: 1));
    await m.koy({'Egg'});
    await m.koy({'Milk'});
    expect(await m.dolap(), {'Egg', 'Milk'});
    await t.pumpWidget(const SizedBox());
    expect(await m.dolap(), {'Egg', 'Milk'});
  });

  testWidgets('Tabak ekranı: bulunanlar düzeltilir ve tek öğün olarak güne girer', (t) async {
    t.view.physicalSize = const Size(412 * 2, 1600 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    messenger.setMockMethodCallHandler(_tanima, (c) async => switch (c.method) {
          'tabak' => List.filled(104, 0)
            ..[0] = 8000
            ..[66] = 5000
            ..[48] = 3000,
          'modelDurumu' => {'durum': 'yok', 'oran': 0.0, 'hata': null},
          _ => null,
        });
    addTearDown(() => messenger.setMockMethodCallHandler(_tanima, null));
    final s = AppStore();
    await s.continueAsGuest();
    await t.pumpWidget(StoreScope(
        store: s, child: const MaterialApp(home: TabakEkrani('/yok.jpg'))));
    await t.pump();
    await t.pump(const Duration(milliseconds: 100));
    final ad = tabakSiniflari[66].ad;
    expect(find.text(ad), findsOneWidget);
    await t.tap(find.byTooltip('Artır').first);
    await t.pump();
    await t.tap(find.text('Yedim, güne ekle'));
    await t.pump(const Duration(seconds: 1));
    expect(s.todayMeals.single.name, contains(ad));
    expect(s.kcalToday, greaterThan(0));
    expect(find.text('Güne eklendi'), findsOneWidget);
  });

  test('Medya: beğeni, yanıt, alıntı, hareket ve sabitleme kayıttan aynen döner', () async {
    final s = AppStore();
    await s.continueAsGuest();
    final a = await s.addPost(text: 'Göğüs günü #Göğüs', tag: 'antrenman', exercise: 'pushup');
    await Future<void>.delayed(const Duration(milliseconds: 3));
    final b = await s.addPost(text: 'Devam', quoted: a.at);
    await s.updatePost(a.copyWith(liked: true, replies: [PostReply(DateTime(2026), 'Süper')]));
    await s.pinPost(s.postAt(a.at)!);
    await s.pinPost(b);
    expect([for (final p in s.posts) p.pinned], [false, true]);
    final x = Post.fromJson(jsonDecode(jsonEncode(s.posts.first.toJson())) as Map<String, dynamic>);
    expect((x.liked, x.replies.single.text, x.exercise), (true, 'Süper', 'pushup'));
    expect(x.hashtags, {'#gogus'});
    final y = Post.fromJson(jsonDecode(jsonEncode(s.posts.last.toJson())) as Map<String, dynamic>);
    expect(s.postAt(y.quoted!)?.text, a.text);
    await s.removePost(a);
    expect(s.posts.single.text, 'Devam');
  });
}

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/koc/haftalik.dart';
import 'package:mentality_fit/koc/oneri.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(loadExerciseCatalog);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(const MethodChannel('mentality_fit/storage'), (_) async => null);
  });

  BodyProfile kisi({bool ev = true, int yas = 25, String hedef = 'Kas kazanmak'}) => BodyProfile(
      name: 'Deneme', heightCm: 180, weightKg: 75, age: yas, sex: 'Erkek', goal: hedef, trainsAtHome: ev);

  Future<AppStore> depo({bool ev = true}) async {
    final s = AppStore();
    await s.load();
    await s.continueAsGuest();
    await s.saveBody(kisi(ev: ev));
    return s;
  }

  test('Anlatılan hareketi bulur', () {
    const sorular = {
      'yere yatıp kalçamı yukarı kaldırdığım hareket': ['bridge', 'legraise'],
      'kollarımı yana açıp omuz hizasına kaldırıyorum': ['lateral', 'reardelt'],
      'dambılı omzuma doğru kıvırıyorum': ['curl'],
      'yerde yüzüstü kollarımla kendimi itiyorum': ['pushup'],
      'bara asılıp kendimi yukarı çekiyorum': ['pullup'],
      'ip atlama': ['hop'],
      'sandalyeye oturur gibi çömelip kalkıyorum': ['airsquat', 'squat', 'dbsquat'],
      'bir adım öne atıp dizimi büküyorum': ['lunge'],
      'dirseklerimin üstünde düz duruyorum karın çalışıyor': ['plank'],
      'karın kası için hareket': ['crunch', 'legraise', 'bicycle', 'sideplank', 'rollout', 'plank', 'twist'],
      'sırtımı çalıştıran hareket': ['superman', 'row', 'seatedrow', 'pulldown', 'backext', 'pullup'],
      'topuklarımı kaldırıp parmak ucuna çıkıyorum': ['calf'],
      'göğüs için barı itiyorum sehpada': ['bench', 'chestpress'],
      'zıplayarak kollarımı ve bacaklarımı açıyorum': ['jack'],
      'squat nasıl yapılır': ['squat', 'airsquat'],
      'şınav': ['pushup'],
      'bacaklarımı bisiklet çevirir gibi': ['bicycle', 'bike'],
      'omuzlarımı kulaklarıma çekiyorum': ['shrug'],
      'triceps için kolumu arkaya açıyorum': ['kickback', 'overheadtri'],
      'popo için hareket': ['bridge', 'thrust', 'glutekick', 'abduct'],
    };
    final yanlis = <String>[];
    sorular.forEach((s, beklenen) {
      final l = hareketBul(s, ev: true);
      final ozet = l.map((e) => '${e.$1.name} [${e.$1.pattern}] ${e.$2.toStringAsFixed(2)}').join('; ');
      // ignore: avoid_print
      print('$s -> $ozet');
      if (l.isEmpty || !l.any((e) => beklenen.contains(e.$1.pattern))) yanlis.add('$s -> $ozet');
    });
    expect(yanlis, isEmpty, reason: yanlis.join('\n'));
  });

  test('Ağrıda o bölgeyi zorlayan hareketi önermez, listeyi de değiştirir', () async {
    for (final ev in [true, false]) {
      final s = await depo(ev: ev);
      for (final (soz, id) in [
        ('Dizim ağrıyor', 'diz'),
        ('belim cok agriyo bugun ne yapayim', 'bel'),
        ('omzum acıyor', 'omuz'),
        ('boynum tutuldu', 'boyun'),
        ('ayak bileğimi burktum', 'ayakbilegi'),
        ('bileğim ağrıyor', 'elbilegi'),
        ('dirseğim sızlıyor', 'dirsek'),
        ('kasığım ağrıyor', 'kalca'),
        ('sırtım ağrıyor', 'sirt'),
        ('karnım ağrıyor', 'karin'),
        ('bacağıma kramp girdi', 'bacak'),
      ]) {
        final o = oneriBul(soz, s)!;
        expect(o.agri, {id}, reason: soz);
        expect(o.kesin, isTrue);
        expect(o.metin, allOf(contains('yapma'), contains('doktor')));
        expect(o.hareketler, isNotEmpty, reason: soz);
        final kacin = agriBolgesi(id)!.kacin;
        for (final h in o.hareketler) {
          expect(kacin, isNot(contains(exerciseById(h).pattern)), reason: '$soz: $h');
        }
        await s.agriYaz(var_: o.agri);
        for (final g in s.haftalik!) {
          expect(g.hareketler.where((h) => kacin.contains(h.hareket.pattern)), isEmpty, reason: soz);
          if (g.odak != null) expect(g.hareketler, isNotEmpty, reason: '$soz ${g.odak}');
        }
        final gecti = oneriBul('ağrım geçti', s)!;
        await s.agriYaz(gecen: gecti.gecen);
        expect(s.agrilar, isEmpty);
      }
    }
  });

  test('Göğüs ağrısında antrenman önermez; ağırlık ve açmak ağrı sayılmaz', () async {
    final s = await depo();
    expect(oneriBul('göğsüm ağrıyor nefes alamıyorum', s)!.metin, contains('112'));
    expect(oneriBul('göğsüm ağrıyor', s)!.hareketler, isEmpty);
    expect(oneriBul('kollarımı yana açıyorum bu hareket ne', s)?.agri ?? const {}, isEmpty);
    expect(oneriBul('ağırlık kaldırma hareketi öner', s)?.agri ?? const {}, isEmpty);
    expect(oneriBul('ağrım var', s)!.metin, contains('Neren'));
    expect(oneriBul('Bugün ne yesem hedefime uyar?', s), isNull);
    expect(oneriBul('Kilom ve serilerim nasıl gidiyor?', s), isNull);
    expect(oneriBul('En sevdiğim yemek ne?', s), isNull);
    expect(oneriBul('Merhaba', s), isNull);
    expect(oneriBul('Bana haftalık program hazırla', s)!.hareketler, isNotEmpty);
  });

  group('Haftalık liste', () {
    // 2026-12-30 çarşamba.
    final car = DateTime(2026, 12, 30, 18);
    WorkoutSet set(String id, int gun, {int r = 10, double kg = 0}) =>
        WorkoutSet(id, kg, r, DateTime(2026, 12, gun, 19));

    test('Yeni kullanıcıya üç gün, aralarda dinlenme', () {
      final p = haftalikPlan(kisi(), const [], DateTime(2026, 12, 28, 9));
      expect([for (final g in p) g.odak != null], [true, false, true, false, true, false, false]);
      expect({for (final g in p) if (g.odak != null) g.odak}.length, 3);
      expect(p.first.hareketler.length, 4);
    });

    test('Kaçan gün ileri kayar, yapılan bölge tekrarlanmaz', () {
      final bos = haftalikPlan(kisi(), const [], car);
      expect(bos.where((g) => g.odak != null).length, 3);
      expect(bos.take(2).every((g) => g.odak == null), isTrue);
      final p = haftalikPlan(kisi(), [set('airsquat', 28), set('lunge', 28)], car);
      expect(p[0].yapilanSet, 2);
      expect(p[2].odak, isNot('Bacak ve kalça'));
      expect(p.skip(2).where((g) => g.odak != null).length, 2);
    });

    test('Bugün set girince liste değişmez, işaretlenir', () {
      final once = haftalikPlan(kisi(), const [], car)[2];
      final h = once.hareketler.first;
      final setler = [for (var i = 0; i < h.set; i++) set(h.hareket.id, 30)];
      final sonra = haftalikPlan(kisi(), setler, car)[2];
      expect(sonra.odak, once.odak);
      expect(sonra.hareketler.map((x) => x.recete), once.hareketler.map((x) => x.recete));
      expect(sonra.bitti(sonra.hareketler.first), isTrue);
      expect(sonra.bitti(sonra.hareketler.last), isFalse);
    });

    test('Tekrar ve ağırlık son antrenmana göre artar', () {
      PlanHareket bul(List<WorkoutSet> s, String id) => haftalikPlan(kisi(ev: false), s, car)
          .expand((g) => g.hareketler)
          .firstWhere((h) => h.hareket.id == id);
      expect(bul(const [], 'squat').recete, '3 set × 10');
      expect(bul([set('squat', 21, kg: 60)], 'squat').recete, '3 set × 11, 60 kg');
      expect(bul([set('squat', 21, r: 12, kg: 60)], 'squat').recete, '3 set × 8, 62,5 kg');
    });

    test('Sık çalışana daha çok gün', () {
      final s = [for (final g in [14, 15, 17, 18, 21, 22, 24, 25]) set('airsquat', g)];
      expect(haftalikPlan(kisi(), s, DateTime(2026, 12, 28)).where((g) => g.odak != null).length, 5);
    });
  });
}

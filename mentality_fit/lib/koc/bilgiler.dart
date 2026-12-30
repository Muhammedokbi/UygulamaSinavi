import 'package:shared_preferences/shared_preferences.dart';

import '../data/coach.dart';
import 'haftalik.dart' show planGunAdlari;
import 'oneri.dart' show agriBolgesi;
import '../data/store.dart';
import '../kamera/fis.dart' show tl;
import '../kopru/spor_yemek.dart';
import '../tarif_kutusu/models.dart';
import '../tarif_kutusu/tarif_kutusu.dart' show yemekOzeti;
import '../data/topluluk.dart' show foldTr;

/// Koçun cevap verirken kullandığı kayıtlar. Hepsi telefondan okunur ve
/// telefonda kalır; ekranda "Koç neleri biliyor?" altında aynen gösterilir.
class KocBilgisi {
  /// (ad, değer), gösterileceği sırayla.
  final List<(String, String)> satirlar;
  const KocBilgisi(this.satirlar);

  String? operator [](String ad) =>
      satirlar.where((s) => s.$1 == ad).firstOrNull?.$2;

  static Future<KocBilgisi> topla(AppStore store) async {
    final body = store.body;
    final hedef = store.targets;
    final prefs = await SharedPreferences.getInstance();
    final yemek =
        yemekOzeti(await (_kitap ??= Book.load()), prefs, store.ownerId, SporYemekKoprusu(store));
    final plan = body == null
        ? null
        : await aiCoach.todayPlan(body, store.bugununPlani!);

    // En çok yenenler: aynı adla güne eklenenler.
    final sayi = <String, int>{};
    for (final m in store.meals) {
      sayi[m.name] = (sayi[m.name] ?? 0) + 1;
    }
    final cok = sayi.entries.toList()..sort((a, b) => b.value.compareTo(a.value));

    final setler = <String, int>{};
    for (final s in store.todaySets) {
      final ad = exerciseById(s.exerciseId).name;
      setler[ad] = (setler[ad] ?? 0) + 1;
    }
    final paylasim = [
      for (final p in store.posts.reversed.take(3))
        if (p.text.isNotEmpty) '"${_kisalt(p.text)}"' else 'Yazısız fotoğraf'
    ];
    final fark = store.weightChange;

    return KocBilgisi([
      if (body != null) ...[
        ('Ad', body.name),
        ('Boy', '${body.heightCm} cm'),
        ('Kilo', '${_kg(body.weightKg)} kg'),
        ('Yaş', '${body.age}'),
        ('Hedef', body.goal),
        ('Çalışma yeri', body.trainsAtHome ? 'Ev' : 'Spor salonu'),
      ],
      if (store.coachNote.isNotEmpty) ('Kendi söyledikleri', store.coachNote.replaceAll('\n', '; ')),
      if (yemek.favoriler.isNotEmpty) ('Favori tarifleri', yemek.favoriler.join('; ')),
      if (cok.isNotEmpty)
        ('En çok yediği', cok.take(3).map((e) => '${e.key} (${e.value} kez)').join(', ')),
      ('Kilo değişimi', fark == 0 ? 'Değişim yok' : '${fark > 0 ? '+' : ''}${_kg(fark)} kg'),
      ('Antrenman serisi', '${store.streak} gün'),
      ('Su serisi', '${store.waterStreak} gün'),
      if (store.arenaXp > 0)
        ('Oyundaki arena', '${store.arenaWins} galibiyet, ${store.arenaCoins} altın'),
      if (paylasim.isNotEmpty) ('Son paylaşımları', paylasim.join(', ')),
      (
        'Bugünkü setleri',
        setler.isEmpty
            ? 'Henüz yok'
            : setler.entries.map((e) => '${e.key} ${e.value} set').join(', ')
      ),
      ('Bugünkü suyu', '${store.waterToday} bardak, hedef ${store.waterGoal} bardak'),
      (
        'Bugün yedikleri',
        store.todayMeals.isEmpty
            ? 'Henüz yok'
            : store.todayMeals.map((m) => '${m.name} (${m.kcal} kcal)').join(', ')
      ),
      if (hedef != null) ...[
        ('Bugün aldığı', '${store.kcalToday} kcal, ${store.proteinToday} g protein'),
        ('Günlük hedefi', '${hedef.calories} kcal, ${hedef.proteinGrams} g protein'),
      ],
      if (yemek.dolap.isNotEmpty) ('Dolabındakiler', yemek.dolap.join(', ')),
      if (yemek.dolapla.isNotEmpty)
        ('Dolabındakilerle yapabileceği tarifler', yemek.dolapla.join('; ')),
      if (store.buAyMarket > 0) ('Bu ay market harcaması', tl(store.buAyMarket)),
      if (yemek.oneriler.isNotEmpty) ('Hedefine uygun tarifler', yemek.oneriler.join('; ')),
      if (store.agrilar.isNotEmpty)
        ('Söylediği ağrılar', store.agrilar.map((a) => agriBolgesi(a)!.ad).join(', ')),
      if (plan != null)
        (
          'Bugün için önerilen antrenman',
          plan.workout.isEmpty ? 'Dinlenme günü' : plan.workout
              .map((w) => '${exerciseById(w.exerciseId).name} ${w.prescription}')
              .join(', ')
        ),
      if (store.haftalik case final hafta?)
        (
          'Bu haftanın listesi',
          [
            for (final g in hafta)
              if (g.odak != null) '${planGunAdlari[g.gun.weekday - 1]} ${g.odak!.toLowerCase()}'
          ].join(', ')
        ),
    ]);
  }

  /// Modele verilen yönerge.
  /// [aday]: sorulan harekete uygulamanın bulduğu karşılıklar.
  String yonergeIle(List<String> aday) => aday.isEmpty
      ? yonerge
      : '$yonerge\n\nSorulan harekete uygulamadaki karşılıklar: ${aday.join(', ')}. '
          'Bunlardan birini adıyla öner ve kısaca nasıl yapıldığını anlat; başka hareket adı verme.';

  String get yonerge => '''
Sen MENTALITY FIT uygulamasının koçusun, adın MF Koç. Konun spor, beslenme ve su. Kullanıcıyla Türkçe ve samimi konuş, "sen" de.
Kurallar:
- Kısa yaz: en çok dört cümle. Program ya da liste istenirse kısa maddeler yaz.
- Aşağıdaki kayıtlar kullanıcının kendisine ait. Soruyla ilgili olanları kullan.
- Kayıtlarda olmayan kişisel bilgiyi ya da kalori sayısını uydurma; bilmediğini söyle.
- Yemek önerirken önce favori ve hedefe uygun tariflere bak. Söylediği alerjiye ve sevmediklerine uy.
- Ağrı, hastalık, ilaç ya da hızlı kilo verme sorulursa doktora yönlendir.

Kullanıcının kayıtları:
${satirlar.map((s) => '- ${s.$1}: ${s.$2}').join('\n')}''';

  static Future<Book>? _kitap;
  static String _kg(double v) => (v == v.roundToDouble() ? '${v.round()}' : v.toStringAsFixed(1))
      .replaceAll('.', ',');
  static String _kisalt(String s) {
    final t = s.replaceAll(RegExp(r'\s+'), ' ');
    return t.length <= 90 ? t : '${t.substring(0, 90)}…';
  }
}

final _kalici = RegExp(r'en sevdig|seviyorum|severim|sevmiyorum|sevmem|alerji|yemiyorum|yemem|'
    r'vejetaryen|vegan|sakat|ameliyat|icmem|icmiyorum');
final _soru = RegExp(r'\?|\b(ne|nedir|neydi|hangi|kac|nasil|neden|mi|mu|miyim|misin|muyum)\b');

/// Sohbette kendisi hakkında kalıcı bir şey söylediyse ("fıstığa alerjim var")
/// true. Sorular sayılmaz.
bool aklindaTut(String mesaj) {
  final m = foldTr(mesaj);
  return m.length <= 160 && _kalici.hasMatch(m) && !_soru.hasMatch(m);
}

/// Bilge telefonda yokken kayıtlardan verilen hazır cevap. Yapay zeka değildir,
/// ekranda da öyle yazar.
String hazirCevap(String mesaj, KocBilgisi b) {
  final m = foldTr(mesaj);
  bool var_(List<String> k) => k.any(m.contains);
  final parca = <String>[];
  void ekle(String ad, String Function(String) f) {
    final v = b[ad];
    if (v != null) parca.add(f(v));
  }

  if (aklindaTut(mesaj)) return 'Bunu aklımda tuttum: $mesaj';
  if (var_(['agri', 'agriyor', 'hasta', 'ilac', 'tansiyon', 'sakat', 'bayil'])) {
    return 'Bunu bir doktora sormak en doğrusu. Ağrı varken antrenmanı bırak.';
  }
  if (var_(['en sevdig', 'favori'])) {
    ekle('Kendi söyledikleri', (v) => 'Bana söylediklerin: $v.');
    ekle('Favori tarifleri', (v) => 'Favori tariflerin: $v.');
    ekle('En çok yediği', (v) => 'En çok yediğin: $v.');
    return parca.isEmpty
        ? 'Henüz bilmiyorum. Yemek bölümünde bir tarifi favorile ya da bana "En sevdiğim yemek mantı" gibi yaz.'
        : parca.join('\n');
  }
  if (RegExp(r'\b(adim|ismim)\b').hasMatch(m)) ekle('Ad', (v) => 'Adın $v.');
  if (var_(['boyum', 'boy ', 'kilom', 'kilo '])) {
    ekle('Boy', (v) => 'Boyun $v.');
    ekle('Kilo', (v) => 'Kilon $v.');
    ekle('Kilo değişimi', (v) => 'Başlangıçtan beri: $v.');
  }
  if (RegExp(r'\bsu(yu|yum|dan)?\b').hasMatch(m)) {
    ekle('Bugünkü suyu', (v) => 'Bugünkü suyun $v.');
  }
  if (m.contains('seri')) {
    ekle('Antrenman serisi', (v) => 'Antrenman serin $v.');
    ekle('Su serisi', (v) => 'Su serin $v.');
  }
  if (m.contains('paylas')) ekle('Son paylaşımları', (v) => 'Son paylaşımların: $v.');
  if (var_(['market', 'harcad', 'harcama', 'masraf']) || RegExp(r'\bfis(im|ler|lerim)?\b').hasMatch(m)) {
    ekle('Bu ay market harcaması', (v) => 'Bu ay kaydettiğin fişlerin toplamı $v.');
    if (parca.isEmpty) return 'Bu ay kayıtlı fişin yok. Kamera bölümünden fişini okutabilirsin.';
  }
  if (var_(['dolap', 'dolab', 'evdeki', 'elimdeki'])) {
    ekle('Dolabındakiler', (v) => 'Dolabında şunlar var: $v.');
    ekle('Dolabındakilerle yapabileceği tarifler', (v) => 'Bunlarla yapabileceklerin: $v.');
    return parca.isEmpty
        ? 'Dolabında ne olduğunu bilmiyorum. Kamera bölümünden buzdolabını tarat, sonra sor.'
        : parca.join('\n');
  }
  if (var_(['ye', 'kalori', 'protein', 'acik', 'tarif']) && !m.contains('yeni')) {
    ekle('Bugün aldığı', (v) => 'Bugün aldığın: $v.');
    ekle('Günlük hedefi', (v) => 'Günlük hedefin: $v.');
    ekle('Hedefine uygun tarifler', (v) => 'Hedefine uygun tarifler: $v.');
  }
  if (var_(['antrenman', 'calis', 'hareket', 'program', 'spor', 'egzersiz'])) {
    ekle('Bugün için önerilen antrenman', (v) => 'Bugün için önerim: $v.');
  }
  return parca.isEmpty
      ? 'Buna hazır cevabım yok. Kilonu, suyunu, serini, bugün ne yiyebileceğini ya da ne çalışacağını sorabilirsin.'
      : parca.join('\n');
}

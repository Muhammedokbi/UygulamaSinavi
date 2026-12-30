import 'dart:math' as math;

import '../data/movement_guides.dart';
import '../data/store.dart';
import '../data/topluluk.dart' show foldTr;
import '../hareket/bilgi.dart';

/// Ağrıyan bölge: o gün yapılmayacak kalıplar ve yerine önerilenler.
class AgriBolgesi {
  final String id, ad;
  final String _kelime;
  final Set<String> kacin;
  final List<String> ev, salon;
  const AgriBolgesi(this.id, this.ad, this._kelime, this.kacin, this.ev, this.salon);
}

const agriBolgeleri = <AgriBolgesi>[
  AgriBolgesi('ayakbilegi', 'Ayak bileğin', r'ayak bile|ayagi|topug|topuk|baldir', {
    'jump', 'hop', 'run', 'walk', 'lunge', 'squat', 'airsquat', 'dbsquat', 'calf', 'burpee', 'jack', 'climber',
    'thruster', 'clean', 'snatch', 'sledpush', 'calfstretch', 'plank', 'pushup',
  }, ['bridge', 'crunch', 'Dead_Bug', 'Superman'],
      ['bench', 'Wide-Grip_Lat_Pulldown', 'Seated_Cable_Rows', 'crunch']),
  AgriBolgesi('elbilegi', 'Bileğin', r'bileg|bilek|\belim|elimin', {
    'pushup', 'climber', 'burpee', 'wrist', 'curl', 'bench', 'ohp', 'clean', 'snatch', 'thruster', 'dip', 'benchdip',
    'pullup', 'row', 'deadlift', 'uprightrow', 'skull', 'pushdown', 'overheadtri', 'kickback', 'swing', 'rollout',
  }, ['airsquat', 'lunge', 'bridge', 'crunch'], ['Leg_Press', 'Lying_Leg_Curls', 'Leg_Extensions', 'crunch']),
  AgriBolgesi('diz', 'Dizin', r'\bdiz', {
    'squat', 'airsquat', 'dbsquat', 'lunge', 'jump', 'hop', 'run', 'burpee', 'jack', 'climber', 'thruster', 'legext',
    'legpress', 'clean', 'snatch', 'sledpush', 'legcurl', 'quadstretch',
  }, ['bridge', 'pushup', 'crunch', 'Superman'],
      ['bench', 'Wide-Grip_Lat_Pulldown', 'Side_Lateral_Raise', 'crunch']),
  AgriBolgesi('bel', 'Belin', r'\bbel(im|in|i|de|den)?\b|belime|belimde', {
    'deadlift', 'goodmorning', 'row', 'swing', 'clean', 'snatch', 'squat', 'dbsquat', 'thruster', 'twist', 'backext',
    'superman', 'toetouch', 'legraise', 'hangraise', 'crunch', 'chop', 'slam', 'sidebend', 'windmill', 'ohp', 'jump',
    'burpee', 'rollout', 'glutekick', 'kickback', 'reardelt',
  }, ['bridge', 'Side_Leg_Raises', 'Incline_Push-Up', 'Dead_Bug'],
      ['Leverage_Chest_Press', 'Wide-Grip_Lat_Pulldown', 'Lying_Leg_Curls', 'curl']),
  AgriBolgesi('omuz', 'Omzun', r'omuz|omzu', {
    'ohp', 'bench', 'pushup', 'dip', 'benchdip', 'lateral', 'frontraise', 'uprightrow', 'pullup', 'snatch', 'clean',
    'overheadtri', 'fly', 'cablefly', 'pullover', 'chestpress', 'thruster', 'climber', 'burpee', 'reardelt', 'slam',
    'swim', 'armcircle', 'pulldown', 'plank', 'jack', 'windmill', 'swing',
  }, ['airsquat', 'lunge', 'bridge', 'crunch'], ['Leg_Press', 'Lying_Leg_Curls', 'Leg_Extensions', 'crunch']),
  AgriBolgesi('boyun', 'Boynun', r'boyun|boynu|ense', {
    'neck', 'crunch', 'bicycle', 'shrug', 'ohp', 'uprightrow', 'snatch', 'clean', 'squat', 'thruster', 'pullup',
    'superman', 'bridge', 'thrust', 'jump', 'burpee',
  }, ['airsquat', 'lunge', 'Side_Leg_Raises', 'Incline_Push-Up'],
      ['Leg_Press', 'Lying_Leg_Curls', 'Leverage_Chest_Press', 'Triceps_Pushdown']),
  AgriBolgesi('dirsek', 'Dirseğin', r'dirse|kolum|kolu(m|n)?\b|pazu', {
    'skull', 'pushdown', 'overheadtri', 'kickback', 'curl', 'pullup', 'dip', 'benchdip', 'bench', 'pushup', 'ohp',
    'row', 'chestpress', 'wrist', 'clean', 'snatch', 'uprightrow', 'pulldown', 'seatedrow', 'burpee', 'climber',
    'invrow', 'thruster',
  }, ['airsquat', 'lunge', 'bridge', 'crunch'], ['Leg_Press', 'Lying_Leg_Curls', 'Leg_Extensions', 'crunch']),
  AgriBolgesi('kalca', 'Kalçan', r'kalca|kasik|kasig', {
    'squat', 'airsquat', 'dbsquat', 'lunge', 'deadlift', 'goodmorning', 'swing', 'abduct', 'legswing', 'thrust',
    'bridge', 'glutekick', 'jump', 'run', 'burpee', 'climber', 'jack', 'legraise', 'hangraise', 'clean', 'snatch',
    'thruster', 'bike', 'legpress', 'hop', 'bicycle',
  }, ['pushup', 'crunch', 'plank', 'Superman'],
      ['bench', 'Wide-Grip_Lat_Pulldown', 'Side_Lateral_Raise', 'Triceps_Pushdown']),
  AgriBolgesi('sirt', 'Sırtın', r'\bsirt|kurek', {
    'deadlift', 'row', 'seatedrow', 'pulldown', 'pullup', 'goodmorning', 'swing', 'backext', 'superman', 'clean',
    'snatch', 'squat', 'twist', 'shrug', 'reardelt', 'invrow', 'pullover', 'slam', 'chop', 'thruster', 'burpee',
    'windmill', 'sidebend', 'toetouch',
  }, ['airsquat', 'lunge', 'bridge', 'Side_Leg_Raises'],
      ['Leg_Press', 'Lying_Leg_Curls', 'Leverage_Chest_Press', 'Triceps_Pushdown']),
  AgriBolgesi('karin', 'Karnın', r'karin|karni|mide', {
    'crunch', 'bicycle', 'legraise', 'hangraise', 'plank', 'sideplank', 'twist', 'rollout', 'climber', 'chop',
    'burpee', 'sidebend', 'jump', 'slam', 'hop', 'run', 'jack',
  }, ['airsquat', 'lunge', 'Side_Leg_Raises', 'Incline_Push-Up'],
      ['Leg_Press', 'Side_Lateral_Raise', 'curl', 'Lying_Leg_Curls']),
  AgriBolgesi('bacak', 'Bacağın', r'bacak|bacag|arka bacak|uyluk', {
    'squat', 'airsquat', 'dbsquat', 'lunge', 'deadlift', 'goodmorning', 'swing', 'jump', 'run', 'hop', 'burpee',
    'climber', 'jack', 'legext', 'legcurl', 'legpress', 'calf', 'clean', 'snatch', 'thruster', 'sledpush', 'bike',
    'legswing', 'abduct', 'bridge', 'thrust', 'glutekick',
  }, ['pushup', 'crunch', 'plank', 'Superman'],
      ['bench', 'Wide-Grip_Lat_Pulldown', 'Side_Lateral_Raise', 'Triceps_Pushdown']),
];

AgriBolgesi? agriBolgesi(String id) => agriBolgeleri.where((b) => b.id == id).firstOrNull;

// "Ağırlık" ve "açıyorum" ağrı değildir.
final _agri = RegExp(r'agri|agiriy|\baci(yo|yor|di)?\b|sizl|sakat|incin|burk|tutuldu|tutulm|zorlad|sislik|sisti|yaral|kramp');
final _gecti = RegExp(r'gecti|agrimiyo|agrim yok|agri yok|agrisi yok|kalmadi|iyilesti|duzeldi');
final _acil = RegExp(r'gogsum\w* (agri|sikis|yan|aci|bask)|gogus agri|nefes(im)? (alam|daral|yetm)|nefes darlig|bayil|'
    r'bas(im)? donuy|carpinti|kirildi|kirik|uyusuyo|uyusma|hissetmiyorum');

/// Koçun hareketle ilgili önerisi; düğmeler [hareketler]den çıkar.
class KocOnerisi {
  final String metin;
  final List<String> hareketler;

  /// Yeni söylenen ya da geçtiği söylenen ağrılar.
  final Set<String> agri, gecen;

  /// Sağlıkla ilgili cevap yapay zekaya bırakılmaz.
  final bool kesin;
  const KocOnerisi(this.metin,
      {this.hareketler = const [], this.agri = const {}, this.gecen = const {}, this.kesin = false});
}

final _hareketIste = RegExp(r'hareket|egzersiz|calistir|nasil yap|adi ne|yapmak ist|calismak ist|gelistir|kaslarim|kasim|'
    r'oner|hangi spor|icin ne yap');
final _bugun = RegExp(r'ne calis|ne yapay|ne yapsam|bugun ne yap|bugunku (antrenman|program|liste)|antrenman oner');
final _haftalik = RegExp(r'haftalik|bu hafta|set listesi|program (yap|hazirla|yaz)|liste hazirla');

/// Mesajda ağrı, bir hareketin tarifi ya da program isteği varsa öneri; yoksa null.
KocOnerisi? oneriBul(String mesaj, AppStore store) {
  final m = foldTr(mesaj);
  final ev = store.body?.trainsAtHome ?? true;
  if (_acil.hasMatch(m)) {
    return const KocOnerisi(
        'Şimdi antrenman yapma, otur ve dinlen. Göğüs ağrısı, nefes darlığı ya da bayılma varsa hemen 112\'yi ara. '
        'Uyuşma, baş dönmesi ya da kırık şüphesi varsa bugün bir doktora görün.',
        kesin: true);
  }

  final bolgeler = [for (final b in agriBolgeleri) if (RegExp(b._kelime).hasMatch(m)) b];
  // "Ayak bileğim" el bileği, "bacak" da ayak bileği sayılmasın.
  if (bolgeler.any((b) => b.id == 'ayakbilegi')) {
    bolgeler.removeWhere((b) => b.id == 'elbilegi' || b.id == 'bacak');
  }
  if (_gecti.hasMatch(m) && (bolgeler.isNotEmpty || store.agrilar.isNotEmpty)) {
    final g = bolgeler.isEmpty ? store.agrilar : {for (final b in bolgeler) b.id};
    if (g.any(store.agrilar.contains)) {
      return KocOnerisi('Sevindim. Listeni eski haline getirdim. İlk gün hafif başla, ağrı dönerse bırak.',
          gecen: g, kesin: true);
    }
  }
  if (_agri.hasMatch(m) && !_gecti.hasMatch(m)) {
    if (bolgeler.isEmpty) {
      return const KocOnerisi(
          'Neren ağrıyor? "Dizim ağrıyor" gibi yaz, bugün neyi yapmayıp yerine ne yapacağını söyleyeyim. '
          'Ağrı şiddetliyse antrenmanı bırak ve doktora git.',
          kesin: true);
    }
    final kacin = {for (final b in bolgeler) ...b.kacin, ...store.kacinilan};
    final iyi = <String>{
      for (final b in bolgeler) ...ev ? b.ev : b.salon,
      ...const ['crunch', 'bridge', 'airsquat', 'pushup', 'Dead_Bug', 'Side_Leg_Raises', 'Superman', 'Incline_Push-Up'],
    }.where((id) => !kacin.contains(exerciseById(id).pattern)).take(3).toList();
    final plan = store.bugununPlani;
    final yapma = {
      for (final h in plan?.hareketler ?? const [])
        if (kacin.contains(h.hareket.pattern)) h.hareket.name as String,
      for (final id in ['squat', 'lunge', 'pushup', 'deadlift', 'ohp', 'pullup', 'crunch', 'jack'])
        if (kacin.contains(id)) exerciseById(id).name,
    }.take(3).join(', ');
    final adlar = iyi.map((id) => exerciseById(id).name).join(', ');
    final kim = bolgeler.map((b) => b.ad).join(' ve ');
    return KocOnerisi(
        iyi.isEmpty
            ? '$kim ağrırken bugün dinlen. Ağrı şiddetliyse ya da birkaç gündür sürüyorsa doktora git.'
            : '$kim ağrıyorsa bugün şunları yapma: $yapma. Onun yerine bunu yap: $adlar. '
                'Haftalık listeni de 3 günlüğüne buna göre değiştirdim. Ağrı artarsa hemen bırak; '
                'şiddetliyse, şişlik varsa ya da birkaç gündür sürüyorsa doktora git.',
        hareketler: iyi,
        agri: {for (final b in bolgeler) b.id},
        kesin: true);
  }

  if (_haftalik.hasMatch(m) || _bugun.hasMatch(m)) {
    final plan = store.haftalik;
    if (plan == null) return null;
    final bugun = store.bugununPlani!;
    final hafta = [
      for (final g in plan)
        if (g.odak != null) '${const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][g.gun.weekday - 1]} ${g.odak!.toLowerCase()}'
    ].join(', ');
    final gun = bugun.odak == null
        ? 'Bugün dinlenme günü, hafif bir yürüyüş yeter.'
        : 'Bugün ${bugun.odak!.toLowerCase()} günü: '
            '${bugun.hareketler.map((h) => '${h.hareket.name} ${h.recete}').join(', ')}.';
    return KocOnerisi(
        _haftalik.hasMatch(m) && hafta.isNotEmpty
            ? 'Bu haftanın listesi hazır: $hafta. $gun Setlerini girdikçe listeyi kendim güncellerim.'
            : gun,
        hareketler: [for (final h in bugun.hareketler) h.hareket.id]);
  }

  final bulunan = hareketBul(mesaj, ev: ev, kacin: store.kacinilan);
  if (bulunan.isEmpty) return null;
  final adiyla = bulunan.first.$2 >= 100;
  if (!adiyla && !_hareketIste.hasMatch(m) && bulunan.first.$2 < 1.2) return null;
  final e = bulunan.first.$1;
  return KocOnerisi(
      adiyla
          ? '${e.name}: ${e.steps.join(' ')} İpucu: ${e.tip}'
          : 'Anlattığına en yakın hareket ${e.name}. ${e.steps.first} Altındaki düğmeden aç, karakter nasıl yapıldığını göstersin.',
      hareketler: [for (final (e, _) in bulunan) e.id]);
}

const _durak = {
  'bir', 'icin', 'gibi', 'olan', 'olur', 'hani', 'var', 'yok', 'ama', 'sonra', 'kadar', 'daha', 'cok', 'hareket', //
  'yapiyorum', 'yapmak', 'yapan', 'istiyorum', 'nasil', 'neydi', 'adini', 'adi', 'unuttum', 'spor', 'egzersiz',
  'bana', 'ben', 'sen', 'bunu', 'sunu', 'hangi', 'calistiran', 'calistir', 'dogru', 'tekrar', 'yavasca', 'kontrollu',
  'kas', 'kasi', 'kasim', 'kasimi', 'kaslarim', 'kaslari', 'kaslarimi', 'gelistiren', 'icinde', 'olsun', 'kalsin', 'zaman', 'biraz', 'sekilde', 'basla', 'sey', 'seyi', 'diye', 'ile', 'veya', 'ya', 'da', 'de',
};

/// Konuşma dilindeki karşılıklar: sorudaki kök -> eklenecek kelimeler.
const _esAnlam = {
  'yat': 'sirtustu uzan', 'comel': 'squat comel', 'otur': 'otur', 'zipl': 'ziplayarak sicra jumping',
  'sicra': 'sicrama ziplayarak', 'kos': 'kosu', 'gobek': 'karin mekik', 'gobeg': 'karin mekik', 'baklav': 'karin mekik',
  'popo': 'kalca', 'pazu': 'biceps kol kivir', 'pazi': 'biceps kol kivir', 'triseps': 'triceps', 'arkakol': 'triceps',
  'kanat': 'sirt cekis', 'gogus': 'gogus', 'gogs': 'gogus', 'sinav': 'sinav', 'mekik': 'mekik',
  'barfik': 'barfiks', 'asil': 'bara asil', 'ipatl': 'ip atlama', 'bacak': 'bacak', 'baldir': 'baldir',
  'kivir': 'kivirarak curl biceps', 'halter': 'bar', 'egil': 'egil kalcadan', 'merdiv': 'basamak',
};

List<String> _kelimeler(String s) => [
      for (final w in foldTr(s).split(RegExp(r'[^a-z0-9]+')))
        if (w.length >= 3 && !_durak.contains(w)) w
    ];

/// Türkçe ekler köke indirilir: "dizimi", "dizlerin" -> "diz".
const _kokler = ['barfiks', 'baras', 'omuz', 'omzu', 'topuk', 'topug', 'gogus', 'gogs', 'sirtustu', 'yuzustu', 'kasik', 'kasig', 'karin', 'karn', 'diz', 'kol', 'bel', 'bar', 'yer'];
String _kok(String w) {
  for (final k in _kokler) {
    if (w.startsWith(k)) return const {'omzu': 'omuz', 'topug': 'topuk', 'gogs': 'gogus', 'kasig': 'kasik', 'karn': 'karin'}[k] ?? k;
  }
  return w.length <= 4 ? w : w.substring(0, 4);
}

/// Hareketlerin konuşma dilindeki tarifleri; aramada hareketin kendi adımlarına eklenir.
const _anlatim = <String, String>{
  'pushup': 'yerde yuzustu kollarimla kendimi vucudumu iterek itiyorum yukari kalkma gogus',
  'pullup': 'demire bara asilip asili kendimi yukari cekme cekiyorum cene',
  'lunge': 'bir adim one atip buyuk adim one dizimi bukup cokme',
  'plank': 'dirseklerimin ustunde dumduz durma sabit bekleme karin tahta gibi',
  'sideplank': 'yan yatip dirsegin ustunde yan durma sabit',
  'superman': 'yuzustu yatip kollarimi bacaklarimi ayni anda havaya kaldirma ucar gibi sirt bel',
  'row': 'egilip agirligi govdeme cekme sirt kanat',
  'seatedrow': 'oturup kabloyu govdeme cekme sirt',
  'pulldown': 'oturup bari yukaridan asagi gogsume cekme sirt kanat',
  'calf': 'topuklarimi kaldirip parmak ucunda ucuna cikma yukselme baldir',
  'airsquat': 'comelip kalkma sandalyeye oturur gibi bacak',
  'squat': 'bar omzumda comelip kalkma bacak',
  'bridge': 'sirtustu yatip kalcami yukari kaldirma kopru popo',
  'thrust': 'sirtim sehpada kalcami yukari itme popo',
  'crunch': 'sirtustu yatip govdemi omuzlarimi kaldirma karin gobek mekik',
  'legraise': 'sirtustu yatip bacaklarimi yukari havaya kaldirma alt karin',
  'bicycle': 'sirtustu yatip dirsegimi karsi dizime degdirme bisiklet pedal cevirir gibi karin',
  'climber': 'sinav durusunda dizlerimi sirayla gogsume cekme kosar gibi',
  'jack': 'ziplayarak kollarimi bacaklarimi acip kapama',
  'burpee': 'yere yatip kalkip ziplama comelip sinav',
  'curl': 'dambili agirligi omzuma dogru kivirma pazu biceps on kol',
  'lateral': 'kollarimi yana acip omuz hizasina kaldirma dambil omuz',
  'frontraise': 'kollarimi one dogru omuz hizasina kaldirma dambil',
  'ohp': 'agirligi basimin ustune yukari itme kaldirma omuz',
  'bench': 'sirtustu sehpada yatip bari gogsumden yukari itme gogus',
  'deadlift': 'yerden bari agirligi kaldirma egilip dogrulma',
  'shrug': 'omuzlarimi kulaklarima dogru cekme silkme trapez',
  'dip': 'paralel barda kendimi asagi indirip yukari itme',
  'benchdip': 'sandalyeye koltuga ellerimi koyup arkamda kendimi indirip kaldirma arka kol',
  'pushdown': 'kabloyu ipi asagi dogru itme arka kol triceps',
  'kickback': 'egilip kolumu arkaya geriye dogru acma arka kol triceps',
  'overheadtri': 'agirligi basimin arkasina indirip kaldirma arka kol triceps',
  'glutekick': 'dort ayak emekleme durusunda bacagimi arkaya yukari itme popo kalca',
  'abduct': 'yan yatip bacagimi yana yukari kaldirma kalca',
  'twist': 'oturup govdemi saga sola dondurme karin yan',
  'swing': 'agirligi bacaklarimin arasindan one sallama',
  'hop': 'ip atlama yerinde ziplama',
  'jump': 'comelip yukari ziplama sicrama',
  'fly': 'sirtustu yatip kollarimi yana acip kapama sarilir gibi gogus',
  'legext': 'oturup bacaklarimi one dogru uzatma makine on bacak',
  'legcurl': 'yuzustu yatip topuklarimi kalcama cekme arka bacak',
  'legpress': 'oturup ayaklarimla agirligi itme makine bacak',
  'hangraise': 'bara asilip dizlerimi bacaklarimi karnima cekme alt karin',
};

class _Dizin {
  final belge = <String, Map<String, double>>{};
  final idf = <String, double>{};

  _Dizin() {
    for (final e in exerciseCatalog) {
      final d = belge[e.pattern] ??= () {
        final d = <String, double>{};
        void ekle(String t, double w) {
          for (final k in {for (final x in _kelimeler(t)) _kok(x)}) {
            d[k] = math.max(d[k] ?? 0, w);
          }
        }

        ekle([...e.steps].join(' '), 1);
        ekle(e.tip, .4);
        ekle((karakterOf(e)?.kaslar.take(2).map((k) => k.$1).join(' ')) ?? '', 1.3);
        ekle(movementGuides[e.pattern]?.title ?? e.name, 1.6);
        ekle(_anlatim[e.pattern] ?? '', 1.6);
        return d;
      }();
      // Türkçe adlar da aranır.
      if (e.home || e.id == e.pattern) {
        for (final x in _kelimeler(e.name)) {
          d[_kok(x)] = math.max(d[_kok(x)] ?? 0, 1.2);
        }
      }
      d[_kok(foldTr(e.muscle))] = math.max(d[_kok(foldTr(e.muscle))] ?? 0, 1);
    }
    final say = <String, int>{};
    for (final d in belge.values) {
      for (final k in d.keys) {
        say[k] = (say[k] ?? 0) + 1;
      }
    }
    say.forEach((k, n) => idf[k] = math.log(1 + belge.length / n));
  }
}

_Dizin? _dizin;
int _dizinBoyu = 0;

/// Anlatılan ya da adı söylenen hareketler, en uygunu önce. Puan 100 ve üstüyse
/// hareketin adı geçmiştir.
List<(Exercise, double)> hareketBul(String anlatim,
    {bool ev = true, Set<String> kacin = const {}, int adet = 3}) {
  if (_dizinBoyu != exerciseCatalog.length) {
    _dizin = _Dizin();
    _dizinBoyu = exerciseCatalog.length;
  }
  final d = _dizin!;
  final m = ' ${_kelimeler(anlatim).join(' ')} ';
  final kelimeler = _kelimeler(anlatim);
  if (kelimeler.isEmpty) return const [];

  double yer(Exercise e) => (e.home == ev ? .3 : 0) + (e.id == e.pattern ? .5 : 0) + (e.level == 'Başlangıç' ? .1 : 0);
  final adla = <(Exercise, double)>[
    for (final e in exerciseCatalog)
      if (!kacin.contains(e.pattern) && _kelimeler(e.name).isNotEmpty)
        if (() {
          final ad = _kelimeler(e.name);
          return m.contains(' ${ad.join(' ')}') && (ad.length > 1 || ad.first.length > 3);
        }())
          (e, 100.0 + _kelimeler(e.name).length * 10 + yer(e))
  ]..sort((a, b) => b.$2.compareTo(a.$2));

  final soru = <String, double>{};
  for (final w in kelimeler) {
    soru[_kok(w)] = 1;
    for (final MapEntry(:key, :value) in _esAnlam.entries) {
      if (w.startsWith(key)) {
        for (final x in value.split(' ')) {
          if (x.isNotEmpty) soru.putIfAbsent(_kok(x), () => .8);
        }
      }
    }
  }
  final toplam = soru.entries.fold(0.0, (t, e) => t + e.value * (d.idf[e.key] ?? 1.5));
  final kalip = <(String, double)>[
    for (final b in d.belge.entries)
      if (!kacin.contains(b.key))
        (
          b.key,
          soru.entries.fold(0.0, (t, e) => t + e.value * (b.value[e.key] ?? 0) * (d.idf[e.key] ?? 0)) / toplam
        )
  ]..sort((a, b) => b.$2.compareTo(a.$2));

  final out = <Exercise>{for (final (e, _) in adla.take(adet)) e};
  final puan = {for (final (e, p) in adla.take(adet)) e: p};
  final esik = math.max(.45, kalip.first.$2 * .6);
  for (final (k, p) in kalip) {
    if (out.length >= adet || p < esik) break;
    if (out.any((e) => e.pattern == k)) continue;
    // Kalıbın içinden adı da uyan, bulunduğu yerde yapılabilen hareket.
    double ad(Exercise e) =>
        yer(e) + {for (final x in _kelimeler(e.name)) _kok(x)}.where(soru.containsKey).length * .4;
    final e = exerciseCatalog.where((e) => e.pattern == k).reduce((a, b) => ad(b) > ad(a) ? b : a);
    out.add(e);
    puan[e] = p;
  }
  return [for (final e in out) (e, puan[e]!)];
}

// Elle yazılmış kamera tarifi olmayan hareketlerin takibi. Ölçü, uygulamanın
// kendi 3D karakteridir: karakterin en çok değişen eklemi izlenir, sabit
// tuttuğu eklemlerin sabit kalması beklenir. Süreli hareketlerde saniye sayılır.
// Saf Dart: hareket/takip.dart da kullanır.

import 'dart:math' as math;

import 'rep_counter.dart';

/// Bir ölçünün hangi eklemlerden geldiği ve anlamlı en küçük değişimi.
/// Değerler, anlamlı en küçük değişim 20 olacak biçimde ölçeklenir.
class _Olcu {
  final double enAz;
  final List<J> eklem; // tek taraf için sol eklemler
  final bool taraf; // sağ ve sol ayrı ölçülür
  const _Olcu(this.enAz, this.eklem, {this.taraf = true});
}

const _olculer = <String, _Olcu>{
  'dirsek': _Olcu(30, [J.lShoulder, J.lElbow, J.lWrist]),
  'koltuk': _Olcu(25, [J.lHip, J.lShoulder, J.lElbow]),
  'kalca': _Olcu(20, [J.lShoulder, J.lHip, J.lKnee]),
  'diz': _Olcu(25, [J.lHip, J.lKnee, J.lAnkle]),
  'ayak': _Olcu(15, [J.lKnee, J.lAnkle, J.lFoot]),
  'bilek': _Olcu(25, [J.lElbow, J.lWrist, J.lIndex]),
  'eller': _Olcu(.5, [J.lShoulder, J.lWrist], taraf: false),
  'ayaklar': _Olcu(.5, [J.lShoulder, J.lAnkle], taraf: false),
  'omuz': _Olcu(.07, [J.nose, J.lShoulder, J.lHip], taraf: false),
  'donus': _Olcu(20, [J.lShoulder, J.lHip], taraf: false),
  'yan': _Olcu(12, [J.lShoulder, J.lHip, J.lKnee], taraf: false),
};

J _sag(J j) => j == J.nose ? j : J.values.byName('r${j.name.substring(1)}');

typedef _V = (double, double, double);
_V _p(Lm l) => l.world ?? (l.x, l.y, 0);
_V _fark(_V a, _V b) => (a.$1 - b.$1, a.$2 - b.$2, a.$3 - b.$3);
_V _orta(_V a, _V b) => ((a.$1 + b.$1) / 2, (a.$2 + b.$2) / 2, (a.$3 + b.$3) / 2);
double _nokta(_V a, _V b) => a.$1 * b.$1 + a.$2 * b.$2 + a.$3 * b.$3;
double _boy(_V a) => math.sqrt(_nokta(a, a));
double _aci(_V a, _V b) {
  final m = _boy(a) * _boy(b);
  return m == 0 ? 0 : math.acos((_nokta(a, b) / m).clamp(-1.0, 1.0)) * 180 / math.pi;
}

double _yana(_V govde, _V uyluk, _V eksen) {
  double y(_V a) => _nokta(a, eksen) / math.max(_boy(a) * _boy(eksen), 1e-6);
  return (y(govde) - y(uyluk)).abs().clamp(0.0, 1.0) * 180 / math.pi;
}

bool _var(Map<J, Lm> m, Iterable<J> js) => js.every((j) => (m[j]?.likelihood ?? 0) > .5);

/// Ölçünün sol ve sağ değeri; görünmeyen taraf NaN, gövde ölçülerinde ikisi aynı.
(double, double) _olc(String ad, Map<J, Lm> m) {
  final o = _olculer[ad]!, k = 20 / o.enAz;
  if (o.taraf) {
    double t(List<J> e) =>
        _var(m, e) ? _aci(_fark(_p(m[e[0]]!), _p(m[e[1]]!)), _fark(_p(m[e[2]]!), _p(m[e[1]]!))) * k : double.nan;
    return (t(o.eklem), t(o.eklem.map(_sag).toList()));
  }
  if (!_var(m, [...o.eklem, ...o.eklem.map(_sag)])) return (double.nan, double.nan);
  _V l(J j) => _p(m[j]!);
  final omuz = _fark(l(J.lShoulder), l(J.rShoulder)), en = math.max(_boy(omuz), 1e-6);
  double v;
  switch (ad) {
    case 'eller':
      v = _boy(_fark(l(J.lWrist), l(J.rWrist))) / en;
    case 'ayaklar':
      v = _boy(_fark(l(J.lAnkle), l(J.rAnkle))) / en;
    default:
      final kalca = _fark(l(J.lHip), l(J.rHip));
      final ust = _orta(l(J.lShoulder), l(J.rShoulder));
      final govde = _fark(ust, _orta(l(J.lHip), l(J.rHip)));
      v = switch (ad) {
        'omuz' => _nokta(_fark(l(J.nose), ust), govde) / math.max(_boy(govde), 1e-6) / en,
        // Sağa ve sola dönüş ayrı uçlardır.
        'donus' => _aci(omuz, kalca) * (omuz.$1 * kalca.$3 - omuz.$3 * kalca.$1 < 0 ? -1 : 1),
        // Gövdenin uyluğa göre yana yatışı; iki yan aynı sayılır.
        _ => _yana(govde, _fark(_orta(l(J.lHip), l(J.rHip)), _orta(l(J.lKnee), l(J.rKnee))), kalca),
      };
  }
  return (v * k, v * k);
}

/// Karakterden çıkarılan tarif: neyin, nereden nereye değiştiği.
class OtoTarif {
  /// Ölçünün adı ve sağ sol nasıl birleşir: 'ort' ortalama, 'fark' iki yanın farkı.
  final String olcu, mod;
  final double bas, uc;

  /// Karakterin sabit tuttuğu eklemler.
  final List<String> sabit;
  const OtoTarif(this.olcu, this.mod, this.bas, this.uc, [this.sabit = const []]);

  List<Object> toJson() => [olcu, mod, bas.round(), uc.round(), sabit];
  factory OtoTarif.fromJson(List<dynamic> j) => OtoTarif(j[0] as String, j[1] as String,
      (j[2] as num).toDouble(), (j[3] as num).toDouble(), (j[4] as List).cast<String>());

  double deger(Map<J, Lm> m, {bool tek = false}) {
    final (l, r) = _olc(olcu, m);
    if (l.isNaN || r.isNaN) {
      final v = l.isNaN ? r : l;
      return mod == 'fark' ? (v - bas).abs() : v;
    }
    if (mod == 'fark') return (l - r).abs();
    // Tek kolla ya da tek bacakla yapılanlarda çalışan taraf ölçülür.
    if (tek) return (l - bas).abs() > (r - bas).abs() ? l : r;
    return (l + r) / 2;
  }

  /// Karakterin eklem yerlerinden tarif çıkarır; belirgin değişim yoksa null.
  static OtoTarif? cikar(List<Map<J, Lm>> kareler) {
    OtoTarif? secilen;
    var enIyi = 19.0;
    final sabit = <String>[];
    for (final ad in _olculer.keys) {
      final v = [for (final k in kareler) _olc(ad, k)];
      (double, double) uclar(Iterable<double> d) => (d.reduce(math.min), d.reduce(math.max));
      final ort = [for (final (l, r) in v) (l + r) / 2], fark = [for (final (l, r) in v) (l - r).abs()];
      for (final (mod, d) in [('ort', ort), ('fark', fark)]) {
        final (a, b) = uclar(d);
        // Eşitlikte ortalama yeğlenir: tek tarafın görünmesi yeter.
        final puan = (b - a) * (mod == 'fark' ? .8 : 1) * (ad == 'omuz' ? .7 : 1);
        if (puan <= enIyi) continue;
        enIyi = puan;
        final basta = (d.first - a).abs() <= (d.first - b).abs();
        secilen = OtoTarif(ad, mod, basta ? a : b, basta ? b : a);
      }
      if (_uyari.containsKey(ad)) {
        final (a, b) = uclar(v.map((e) => e.$1));
        final (c, d) = uclar(v.map((e) => e.$2));
        if (math.max(b - a, d - c) < 10) sabit.add(ad);
      }
    }
    final s = secilen;
    return s == null
        ? null
        : OtoTarif(s.olcu, s.mod, s.bas, s.uc, [for (final x in sabit) if (x != s.olcu) x]);
  }
}

const _uyari = {
  'dirsek': 'Dirseklerin oynuyor, kolların aynı açıda kalsın.',
  'koltuk': 'Üst kolun oynuyor, onu sabit tut.',
  'kalca': 'Gövdeni sallama, kalçan sabit kalsın.',
  'diz': 'Dizlerin oynuyor, bacakların sabit kalsın.',
};

const _tekTaraf = r'Alternat|(One|Single)[-_](Arm|Leg)|One-Legged|Tek_|Cross-Body|Concentration';

/// Karakterle karşılaştıran tekrar sayacı.
TrackSpec otoSpec(String exerciseId, OtoTarif t) {
  final o = _olculer[t.olcu]!;
  final iki = !o.taraf || t.mod == 'fark';
  final tek = RegExp(_tekTaraf).hasMatch(exerciseId);
  final delta = t.uc - t.bas;
  final pay = delta.abs() * .5, yumusat = delta.abs() < 60 ? .22 : .4;
  // Kare kare titremeyi yumuşatır; küçük hareketler ancak böyle ayırt edilir.
  var suz = double.nan;
  double olc(Map<J, Lm> m) {
    final v = t.deger(m, tek: tek);
    return suz = v.isNaN || suz.isNaN ? v : suz + (v - suz) * yumusat;
  }

  final range = Range(olc, (t.bas - pay, t.bas + pay), (r) => r + delta * .7);
  double sapma(String ad, Map<J, Lm> m, Map<J, Lm> s) {
    final (a, b) = _olc(ad, m);
    final (c, d) = _olc(ad, s);
    final v = [for (final x in [a - c, b - d]) if (!x.isNaN) x.abs()];
    return v.isEmpty ? 0 : v.reduce(math.min) * _olculer[ad]!.enAz / 20;
  }

  return TrackSpec(
    exerciseId: exerciseId,
    required: {...o.eklem, ...o.eklem.map(_sag)}.toList(),
    setup: switch (t.olcu) {
      _ when iki => 'Telefonu karşına koy, tüm vücudun görünsün. Karakterle aynı yerden başla.',
      _ => 'Telefonu yanına, hafif çaprazına koy; tüm vücudun görünsün. Karakterle aynı yerden başla.',
    },
    further: 'Yarım tekrar: karakterin gittiği yere kadar git.',
    atBottom: 'Tam nokta, kontrollü dön.',
    progress: (m) => range.progress(range.measure(m), t.bas),
    range: range,
    esik: (.45, .3),
    side: !iki,
    formJoints: {...o.eklem, ...o.eklem.map(_sag)},
    formCheck: (m, start) {
      for (final ad in t.sabit) {
        if (sapma(ad, m, start) > 40) return _uyari[ad];
      }
      return null;
    },
  );
}

/// Karakterin gösterdiği kalıptan belirgin ayrılan hareketler.
const _ozel = <String, OtoTarif>{
  'Flutter_Kicks': OtoTarif('kalca', 'fark', 0, 25),
  'Scissor_Kick': OtoTarif('kalca', 'fark', 0, 35),
  'Leg_Lift': OtoTarif('kalca', 'fark', 0, 35),
  'Tuck_Crunch': OtoTarif('kalca', 'ort', 100, 70),
  'Alternate_Heel_Touchers': OtoTarif('yan', 'ort', 0, 25),
  'Svend_Press': OtoTarif('dirsek', 'ort', 60, 110),
  'Rack_Delivery': OtoTarif('dirsek', 'ort', 105, 40),
  'Exercise_Ball_Pull-In': OtoTarif('kalca', 'ort', 170, 90),
  'Scapular_Pull-Up': OtoTarif('omuz', 'ort', 40, 75),
};

/// Karakterin kalıbı bu harekete tam uymuyor; tarifi elle yazıldı.
bool ozelTarifli(String id) => _ozel.containsKey(id);

/// Durmadan hareket edilen süreli kalıplar; diğer süreliler duruş ya da germedir.
const _kosu = {
  'run', 'walk', 'bike', 'swim', 'sledpush', 'hop', 'jump', 'jack', 'climber', 'armcircle', 'burpee', //
};

/// Parmak ve ön kol dönüşünü kamera göremiyor; çalışılan süre sayılır.
final _izlenmez = RegExp('Pronation|Supination|Finger_Curls|Pinch|Squeeze|Roller|Wrist_Rotations|Battling_Ropes|Box_S');

/// Hareketin kamera sayacı. Her hareket izlenir; [ayrinti] duruşun da
/// (diz, bel, kalça) denetlenip denetlenmediğidir.
({Sayac Function() yap, bool ayrinti}) takipFor(
    String id, String pattern, {required bool timed, OtoTarif? tarif}) {
  final elle = trackSpecFor(id, pattern);
  if (elle != null) return (yap: () => RepCounter(elle), ayrinti: true);
  final t = _izlenmez.hasMatch(id) ? null : _ozel[id] ?? tarif;
  if (timed || t == null) {
    final kosu = _kosu.contains(pattern) || !timed && !id.contains('Pinch');
    return (yap: () => SureSayaci(hareketli: kosu, plank: pattern == 'plank'), ayrinti: false);
  }
  return (yap: () => RepCounter(otoSpec(id, t)), ayrinti: false);
}

/// Süreli hareketler: koşu gibi olanlarda hareket ettikçe, duruş ve germede
/// kıpırdamadıkça saniye sayar. Kadrajdan çıkınca durur.
class SureSayaci extends Sayac {
  final bool hareketli, plank;
  SureSayaci({required this.hareketli, this.plank = false});

  static const hedef = 30;

  @override
  bool get sureli => true;
  @override
  String get setup => hareketli
      ? 'Telefonu yanına koy, tüm vücudun görünsün. Başlayınca süre işler.'
      : 'Telefonu yanına koy, tüm vücudun görünsün. Duruşa geçince süre işler.';
  @override
  int get good => _toplam.inSeconds;
  @override
  int partial = 0;

  Duration _toplam = Duration.zero;
  DateTime? _son;
  Map<J, Lm> _once = const {};
  DateTime? _onceAt;
  double _hiz = 0;
  bool _isliyor = false;

  static const _iskelet = [
    J.lShoulder, J.rShoulder, J.lElbow, J.rElbow, J.lWrist, J.rWrist, //
    J.lHip, J.rHip, J.lKnee, J.rKnee, J.lAnkle, J.rAnkle,
  ];

  @override
  RepState update(Map<J, Lm> m, {DateTime? at}) {
    final simdi = at ?? DateTime.now();
    final gorunen = [for (final j in _iskelet) if ((m[j]?.likelihood ?? 0) > .5) j];
    final gecen = _son == null ? Duration.zero : simdi.difference(_son!);
    _son = simdi;
    if (gorunen.length < 6) {
      _once = const {};
      _isliyor = false;
      return RepState(good, partial, _pay, 'Tüm vücudun kadrajda olsun, biraz geri çekil.',
          CueTone.warn, false);
    }
    // Eklemlerin gövde boyuna göre saniyedeki yolu; 0,2 saniyede bir ölçülür.
    if (_once.isEmpty) {
      _once = m;
      _onceAt = simdi;
    } else if (simdi.difference(_onceAt!).inMilliseconds >= 200) {
      final ortak = [for (final j in gorunen) if ((_once[j]?.likelihood ?? 0) > .5) j];
      final xs = [for (final j in gorunen) m[j]!.x], ys = [for (final j in gorunen) m[j]!.y];
      final boy = math.max(xs.reduce(math.max) - xs.reduce(math.min), ys.reduce(math.max) - ys.reduce(math.min));
      if (ortak.isNotEmpty && boy > 0) {
        final yollar = [
          for (final j in ortak)
            math.sqrt(math.pow(m[j]!.x - _once[j]!.x, 2) + math.pow(m[j]!.y - _once[j]!.y, 2)) / boy
        ]..sort();
        // En çok oynayan dörtte bir: koşuda bacaklar, kol çevirmede kollar.
        final ust = yollar.sublist(yollar.length * 3 ~/ 4);
        final v = ust.reduce((a, b) => a + b) / ust.length * 1000 / simdi.difference(_onceAt!).inMilliseconds;
        _hiz = _hiz * .6 + v * .4;
      }
      _once = m;
      _onceAt = simdi;
    }
    String? sorun;
    if (hareketli) {
      if (_hiz < .12) sorun = good == 0 ? setup : 'Durdun, devam edince süre işler.';
    } else if (_hiz > .35) {
      sorun = good == 0 ? 'Duruşa geç ve kıpırdama.' : 'Kıpırdadın, süre durdu. Duruşa dön.';
    } else if (plank) {
      final a = _govde(m);
      if (!a.isNaN && a < 150) sorun = 'Kalçanı düz tut, vücudun tek çizgi olsun.';
    }
    if (sorun != null) {
      if (_isliyor) partial++;
      _isliyor = false;
      return RepState(good, partial, _pay, sorun, good == 0 && !plank ? CueTone.info : CueTone.warn, true);
    }
    // Kare gecikirse arada geçen süre sayılmaz.
    if (_isliyor && gecen < const Duration(seconds: 1)) _toplam += gecen;
    _isliyor = true;
    final cue = good >= hedef
        ? '$good saniye oldu. Kaydedebilir ya da sürdürebilirsin.'
        : hareketli
            ? 'Güzel, devam et: $good saniye.'
            : 'Böyle kal, nefes al: $good saniye.';
    return RepState(good, partial, _pay, cue, CueTone.good, true);
  }

  double get _pay => (_toplam.inMilliseconds / (hedef * 1000)).clamp(0.0, 1.0);

  static double _govde(Map<J, Lm> m) {
    final v = [
      for (final e in const [
        [J.lShoulder, J.lHip, J.lAnkle],
        [J.rShoulder, J.rHip, J.rAnkle]
      ])
        if (_var(m, e)) angle3At(m[e[0]]!, m[e[1]]!, m[e[2]]!)
    ];
    return v.isEmpty ? double.nan : v.reduce((a, b) => a + b) / v.length;
  }
}

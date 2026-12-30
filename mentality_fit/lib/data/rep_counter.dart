// Kameradan gelen vücut noktalarına (eller, dirsekler, dizler, ayaklar...)
// bakarak tekrarları sayar ve hareketin doğru yapılıp yapılmadığını söyler.
// Saf Dart: kamera/ML Kit'e bağlı değil, test edilebilir.

import 'dart:math' as math;

enum J {
  nose,
  lShoulder,
  rShoulder,
  lElbow,
  rElbow,
  lWrist,
  rWrist,
  lHip,
  rHip,
  lKnee,
  rKnee,
  lAnkle,
  rAnkle,
}

class Lm {
  final double x, y, likelihood;
  const Lm(this.x, this.y, [this.likelihood = 1]);
}

double angleAt(Lm a, Lm b, Lm c) {
  final v1x = a.x - b.x, v1y = a.y - b.y, v2x = c.x - b.x, v2y = c.y - b.y;
  final dot = v1x * v2x + v1y * v2y;
  final m = math.sqrt(v1x * v1x + v1y * v1y) * math.sqrt(v2x * v2x + v2y * v2y);
  if (m == 0) return 180;
  return math.acos((dot / m).clamp(-1.0, 1.0)) * 180 / math.pi;
}

enum CueTone { info, good, warn }

class RepState {
  final int good;
  final int partial;
  final double progress; // 0 = başlangıç pozisyonu, 1 = hareketin tam noktası
  final String cue;
  final CueTone tone;
  final bool bodyVisible;
  /// Hatanın olduğu eklemler; iskelette kırmızı çizilir.
  final Set<J> faults;
  const RepState(this.good, this.partial, this.progress, this.cue, this.tone, this.bodyVisible,
      [this.faults = const {}]);
}

/// Bir hareketin kamera ile nasıl takip edileceği.
class TrackSpec {
  final String exerciseId;
  final List<J> required;
  final String setup; // başlangıç talimatı
  final String further; // yarım tekrarda söylenecek
  final String atBottom; // tam noktaya ulaşınca
  /// Vücut noktalarından 0..1 ilerleme üretir.
  final double Function(Map<J, Lm>) progress;
  /// Tam noktadayken form kontrolü; sorun varsa uyarı döner.
  final String? Function(Map<J, Lm>)? formCheck;
  /// Yandan çekilen hareketler: tek tarafın görünmesi yeter.
  final bool side;
  /// Form hatasında kırmızı gösterilecek eklemler.
  final Set<J> formJoints;
  /// Sağ ve sol kolun birlikte çalışması beklenir.
  final bool symmetricArms;
  const TrackSpec({
    required this.exerciseId,
    required this.required,
    required this.setup,
    required this.further,
    required this.atBottom,
    required this.progress,
    this.formCheck,
    this.side = false,
    this.formJoints = const {},
    this.symmetricArms = false,
  });
}

double _avgAngle(Map<J, Lm> m, J a1, J b1, J c1, J a2, J b2, J c2) {
  final l = [m[a1], m[b1], m[c1]], r = [m[a2], m[b2], m[c2]];
  bool ok(List<Lm?> s) => s.every((e) => e != null && e.likelihood > .5);
  final vals = <double>[
    if (ok(l)) angleAt(l[0]!, l[1]!, l[2]!),
    if (ok(r)) angleAt(r[0]!, r[1]!, r[2]!),
  ];
  if (vals.isEmpty) return double.nan;
  return vals.reduce((a, b) => a + b) / vals.length;
}

/// Açıyı "dinlenme" ve "aktif" değerleri arasında 0..1'e çevirir.
double _lerpAngle(double angle, double rest, double active) =>
    angle.isNaN ? 0 : ((rest - angle) / (rest - active)).clamp(0.0, 1.0);

double _knee(Map<J, Lm> m) =>
    _avgAngle(m, J.lHip, J.lKnee, J.lAnkle, J.rHip, J.rKnee, J.rAnkle);
double _elbow(Map<J, Lm> m) =>
    _avgAngle(m, J.lShoulder, J.lElbow, J.lWrist, J.rShoulder, J.rElbow, J.rWrist);

String? _kneesCaving(Map<J, Lm> m) {
  final lk = m[J.lKnee], rk = m[J.rKnee], la = m[J.lAnkle], ra = m[J.rAnkle];
  if ([lk, rk, la, ra].any((e) => e == null || e.likelihood < .5)) return null;
  final kneeW = (lk!.x - rk!.x).abs(), ankleW = (la!.x - ra!.x).abs();
  return kneeW < ankleW * .75 ? 'Dizlerin içe kapanıyor, dışa doğru it.' : null;
}

const _legs = [J.lHip, J.rHip, J.lKnee, J.rKnee, J.lAnkle, J.rAnkle];
const _arms = [J.lShoulder, J.rShoulder, J.lElbow, J.rElbow, J.lWrist, J.rWrist];

const _torso = [J.lShoulder, J.rShoulder, J.lHip, J.rHip];
const _kneeJoints = {J.lKnee, J.rKnee, J.lAnkle, J.rAnkle};
const _hipJoints = {J.lShoulder, J.rShoulder, J.lHip, J.rHip};

double _hip(Map<J, Lm> m) =>
    _avgAngle(m, J.lShoulder, J.lHip, J.lKnee, J.rShoulder, J.rHip, J.rKnee);
double _armpit(Map<J, Lm> m) =>
    _avgAngle(m, J.lHip, J.lShoulder, J.lElbow, J.rHip, J.rShoulder, J.rElbow);

/// Açı büyüdükçe ilerleyen hareketler (kolu ya da kalçayı açma).
double _opening(double angle, double rest, double active) =>
    angle.isNaN ? 0 : ((angle - rest) / (active - rest)).clamp(0.0, 1.0);

/// Gövdenin dikeyden sapması (derece).
double _lean(Map<J, Lm> m) {
  for (final (s, h) in [(J.lShoulder, J.lHip), (J.rShoulder, J.rHip)]) {
    final a = m[s], b = m[h];
    if (a == null || b == null || a.likelihood < .5 || b.likelihood < .5) continue;
    return math.atan2((a.x - b.x).abs(), (b.y - a.y).abs()) * 180 / math.pi;
  }
  return 0;
}

String? _swinging(Map<J, Lm> m) =>
    _lean(m) > 25 ? 'Gövdeni sallama, dik dur ve ağırlığı azalt.' : null;
String? _tooUpright(Map<J, Lm> m) =>
    _lean(m) < 20 ? 'Kalçadan öne eğil, gövden dik kalıyor.' : null;

/// Hareketin kamera tarifi; yoksa null (kamera takibi desteklenmiyor).
TrackSpec? trackSpecFor(String exerciseId, String pattern) =>
    trackSpecs[exerciseId] ?? trackSpecs[pattern];

TrackSpec _spec(String id, List<J> need, String setup, String further, String done,
        double Function(Map<J, Lm>) progress,
        {String? Function(Map<J, Lm>)? form,
        Set<J> joints = const {},
        bool side = false,
        bool symmetric = false}) =>
    TrackSpec(
        exerciseId: id,
        required: need,
        setup: setup,
        further: 'Yarım tekrar: $further',
        atBottom: done,
        progress: progress,
        formCheck: form,
        formJoints: joints,
        side: side,
        symmetricArms: symmetric);

const _sideView = 'Telefonu yanına koy, yandan tüm vücudun görünsün.';
const _frontView = 'Telefonu karşına koy, kolların ve gövden görünsün.';

final trackSpecs = <String, TrackSpec>{
  'dbsquat': _spec('dbsquat', _legs, 'Telefonu karşına koy, tüm vücudun görünsün.',
      'uyluklar yere paralel olana kadar in.', 'Güzel derinlik, şimdi kalk!',
      (m) => _lerpAngle(_knee(m), 165, 100), form: _kneesCaving, joints: _kneeJoints),
  'jump': _spec('jump', _legs, 'Telefonu karşına koy, sıçrayınca da kadrajda kal.',
      'daha çok çömel.', 'Şimdi sıçra!', (m) => _lerpAngle(_knee(m), 165, 115),
      form: _kneesCaving, joints: _kneeJoints),
  'deadlift': _spec('deadlift', [..._torso, J.lKnee, J.rKnee], _sideView,
      'kalçanı daha çok geriye gönder.', 'Şimdi kalçanı öne iterek doğrul!',
      (m) => _lerpAngle(_hip(m), 165, 105), side: true),
  'goodmorning': _spec('goodmorning', [..._torso, ..._legs], _sideView, 'biraz daha öne eğil.',
      'Şimdi doğrul!', (m) => _lerpAngle(_hip(m), 165, 110), side: true, form: (m) {
    final k = _knee(m);
    return !k.isNaN && k < 125 ? 'Dizlerini fazla büküyorsun, kalçadan eğil.' : null;
  }, joints: _kneeJoints),
  'swing': _spec('swing', [..._torso, J.lKnee, J.rKnee], _sideView,
      'kalçanı daha çok geriye gönder.', 'Kalçanı sertçe öne it!',
      (m) => _lerpAngle(_hip(m), 165, 115), side: true),
  'row': _spec('row', [..._arms, J.lHip, J.rHip], _sideView, 'dirseğini daha çok geriye çek.',
      'Kürek kemiklerini sık, yavaşça indir.', (m) => _lerpAngle(_elbow(m), 155, 90),
      side: true, form: _tooUpright, joints: _hipJoints),
  'seatedrow': _spec('seatedrow', [..._arms, J.lHip, J.rHip], _sideView,
      'dirseğini daha çok geriye çek.', 'Kürek kemiklerini sık, yavaşça bırak.',
      (m) => _lerpAngle(_elbow(m), 155, 85), side: true, form: _swinging, joints: _hipJoints),
  'pulldown': _spec('pulldown', _arms, _frontView, 'tutacağı göğsüne kadar çek.',
      'Yavaşça bırak.', (m) => _lerpAngle(_elbow(m), 155, 80), symmetric: true),
  'pullup': _spec('pullup', _arms, _frontView, 'çeneni barın üstüne çıkar.',
      'Harika, kontrollü in.', (m) => _lerpAngle(_elbow(m), 155, 75), symmetric: true),
  'uprightrow': _spec('uprightrow', _arms, _frontView, 'dirseklerini daha yukarı çek.',
      'Yavaşça indir.', (m) => _lerpAngle(_elbow(m), 155, 85), symmetric: true),
  'lateral': _spec('lateral', [..._arms, J.lHip, J.rHip], _frontView,
      'kollarını omuz hizasına kadar kaldır.', 'Omuz hizası tamam, yavaşça indir.',
      (m) => _opening(_armpit(m), 25, 78), symmetric: true, form: (m) {
    return _armpit(m) > 115 ? 'Kollarını omuz hizasından yukarı kaldırma.' : null;
  }, joints: _arms.toSet()),
  'frontraise': _spec('frontraise', [..._arms, J.lHip, J.rHip], _sideView,
      'kolunu omuz hizasına kadar kaldır.', 'Omuz hizası tamam, yavaşça indir.',
      (m) => _opening(_armpit(m), 25, 78), side: true, form: _swinging, joints: _hipJoints),
  'pushdown': _spec('pushdown', _arms, _sideView, 'kolunu tam aç.', 'Sık ve yavaşça dön.',
      (m) => _opening(_elbow(m), 95, 155), side: true),
  'overheadtri': _spec('overheadtri', _arms, _sideView, 'kolunu yukarıda tam aç.',
      'Tam açık, yavaşça indir.', (m) => _opening(_elbow(m), 85, 155), side: true),
  'kickback': _spec('kickback', [..._arms, J.lHip, J.rHip], _sideView, 'kolunu geriye tam aç.',
      'Bir saniye sık.', (m) => _opening(_elbow(m), 95, 155),
      side: true, form: _tooUpright, joints: _hipJoints),
  'chestpress': _spec('chestpress', _arms, _sideView, 'kollarını tam aç.', 'Yavaşça geri dön.',
      (m) => _opening(_elbow(m), 85, 155), side: true),
  'dip': _spec('dip', _arms, _sideView, 'biraz daha in.', 'Şimdi yukarı it!',
      (m) => _lerpAngle(_elbow(m), 155, 100), side: true),
  'benchdip': _spec('benchdip', _arms, _sideView, 'biraz daha in.', 'Şimdi yukarı it!',
      (m) => _lerpAngle(_elbow(m), 155, 100), side: true),
  'crunch': _spec('crunch', [..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'omuzlarını daha çok kaldır.',
      'Karnını sık, yavaşça in.', (m) => _lerpAngle(_hip(m), 128, 100), side: true),
  'legraise': _spec('legraise', [..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'bacaklarını daha çok kaldır.',
      'Yavaşça indir, belin yerde kalsın.', (m) => _lerpAngle(_hip(m), 160, 105), side: true),
  'hangraise': _spec('hangraise', [..._torso, J.lKnee, J.rKnee], _sideView,
      'dizlerini daha yukarı çek.', 'Sallanmadan indir.', (m) => _lerpAngle(_hip(m), 160, 100),
      side: true),
  'bridge': _spec('bridge', [..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'kalçanı daha yukarı kaldır.',
      'Kalçanı sık, yavaşça indir.', (m) => _opening(_hip(m), 128, 160), side: true),
  'thrust': _spec('thrust', [..._torso, J.lKnee, J.rKnee], _sideView,
      'kalçanı daha yukarı kaldır.', 'Kalçanı sık, yavaşça indir.',
      (m) => _opening(_hip(m), 110, 160), side: true),
  'airsquat': TrackSpec(
    exerciseId: 'airsquat',
    required: _legs,
    setup: 'Telefonu karşına koy, tüm vücudun görünsün. Dik dur ve başla.',
    further: 'Yarım tekrar: uyluklar yere paralel olana kadar in.',
    atBottom: 'Güzel derinlik, şimdi kalk!',
    progress: (m) => _lerpAngle(_knee(m), 165, 100),
    formCheck: _kneesCaving,
    formJoints: _kneeJoints,
  ),
  'squat': TrackSpec(
    exerciseId: 'squat',
    required: _legs,
    setup: 'Telefonu karşına koy, tüm vücudun görünsün. Dik dur ve başla.',
    further: 'Yarım tekrar: uyluklar yere paralel olana kadar in.',
    atBottom: 'Güzel derinlik, şimdi kalk!',
    progress: (m) => _lerpAngle(_knee(m), 165, 100),
    formCheck: _kneesCaving,
    formJoints: _kneeJoints,
  ),
  'lunge': TrackSpec(
    exerciseId: 'lunge',
    required: _legs,
    setup: 'Telefonu yanına koy, yandan görüneceğin şekilde dur.',
    further: 'Yarım tekrar: arka dizini yere yaklaştır.',
    atBottom: 'Tamam, şimdi geri it!',
    side: true,
    progress: (m) => _lerpAngle(_knee(m), 165, 105),
  ),
  'pushup': TrackSpec(
    exerciseId: 'pushup',
    required: [..._arms, J.lHip, J.rHip, J.lAnkle, J.rAnkle],
    setup: 'Telefonu yere, yanına koy; yandan görüneceğin şekilde şınav pozisyonuna geç.',
    further: 'Yarım tekrar: göğsünü yere daha çok yaklaştır.',
    atBottom: 'Çok iyi, şimdi it!',
    side: true,
    formJoints: _hipJoints,
    progress: (m) => _lerpAngle(_elbow(m), 155, 95),
    formCheck: (m) {
      final a = _avgAngle(m, J.lShoulder, J.lHip, J.lAnkle, J.rShoulder, J.rHip, J.rAnkle);
      return !a.isNaN && a < 150 ? 'Kalçanı düz tut, vücudun tek çizgi olsun.' : null;
    },
  ),
  'curl': TrackSpec(
    exerciseId: 'curl',
    required: _arms,
    setup: 'Karşıdan dur, kolların ve omuzların görünsün.',
    further: 'Yarım tekrar: dambılı omzuna kadar kaldır.',
    atBottom: 'Tepe nokta, yavaşça indir.',
    progress: (m) => _lerpAngle(_elbow(m), 150, 60),
    formCheck: _swinging,
    formJoints: _hipJoints,
    side: true,
  ),
  'ohp': TrackSpec(
    exerciseId: 'ohp',
    required: [..._arms, J.nose],
    setup: 'Karşıdan dur, eller omuz hizasında başla.',
    further: 'Yarım tekrar: kollarını başının üstünde tam aç.',
    atBottom: 'Kollar tam açık, kontrollü indir.',
    symmetricArms: true,
    // Burada "aktif" nokta kolların açık olması: açı büyüdükçe ilerleme artar.
    progress: (m) {
      final a = _elbow(m);
      return a.isNaN ? 0 : ((a - 95) / (160 - 95)).clamp(0.0, 1.0);
    },
  ),
  'jack': TrackSpec(
    exerciseId: 'jack',
    required: [J.nose, J.lShoulder, J.rShoulder, J.lWrist, J.rWrist, J.lAnkle, J.rAnkle],
    setup: 'Karşıdan dur, tüm vücudun görünsün. Ayaklar bitişik başla.',
    further: 'Yarım tekrar: kollarını başının üstüne kadar kaldır.',
    atBottom: 'Kollar yukarıda, şimdi kapat!',
    formJoints: _kneeJoints,
    progress: (m) {
      final sy = (m[J.lShoulder]!.y + m[J.rShoulder]!.y) / 2;
      final ny = m[J.nose]!.y;
      final wy = (m[J.lWrist]!.y + m[J.rWrist]!.y) / 2;
      final unit = (sy - ny).abs() * 2;
      return unit == 0 ? 0 : ((sy - wy) / unit).clamp(0.0, 1.0);
    },
    formCheck: (m) {
      final shoulderW = (m[J.lShoulder]!.x - m[J.rShoulder]!.x).abs();
      final feetW = (m[J.lAnkle]!.x - m[J.rAnkle]!.x).abs();
      return feetW < shoulderW * 1.2 ? 'Ayaklarını da omuz genişliğinden fazla aç.' : null;
    },
  ),
};

class RepCounter {
  final TrackSpec spec;
  RepCounter(this.spec);

  int good = 0;
  int partial = 0;
  bool _inRep = false;
  bool _reached = false;
  double _maxProgress = 0;
  String? _formIssue;
  Set<J> _faults = const {};
  DateTime? _startedAt;
  String _lastCue = '';
  CueTone _lastTone = CueTone.info;

  static const _startAt = .25; // bu ilerlemeyi geçince tekrar başladı sayılır
  static const _restAt = .12; // bunun altına dönünce tekrar bitti sayılır

  void reset() {
    good = partial = 0;
    _inRep = _reached = false;
    _maxProgress = 0;
    _formIssue = null;
    _faults = const {};
    _lastCue = '';
  }

  /// Bu süreden kısa tekrar savurma sayılır.
  static const _tooFast = Duration(milliseconds: 700);

  bool _visible(Map<J, Lm> m) {
    bool seen(J j) => (m[j]?.likelihood ?? 0) > .5;
    if (!spec.side) return spec.required.every(seen);
    // Yandan bakışta uzak taraf gizli kalır; bir tarafın tamamı yeter.
    return ['l', 'r'].any((far) => spec.required
        .where((j) => !(j.name.startsWith(far) && j != J.nose))
        .every(seen));
  }

  String? _asymmetry(Map<J, Lm> m) {
    if (!spec.symmetricArms) return null;
    final l = angleAt(m[J.lShoulder]!, m[J.lElbow]!, m[J.lWrist]!);
    final r = angleAt(m[J.rShoulder]!, m[J.rElbow]!, m[J.rWrist]!);
    return (l - r).abs() > 35 ? 'Bir kolun geride kalıyor, ikisini birlikte çalıştır.' : null;
  }

  /// [at] verilirse tekrarın hızı da denetlenir.
  RepState update(Map<J, Lm> m, {DateTime? at}) {
    final visible = _visible(m);
    if (!visible) {
      return RepState(good, partial, 0,
          'Tüm vücudun kadrajda olsun, biraz geri çekil.', CueTone.warn, false);
    }
    final p = spec.progress(m);

    if (!_inRep && p > _startAt) {
      _inRep = true;
      _reached = false;
      _maxProgress = p;
      _formIssue = null;
      _faults = const {};
      _startedAt = at;
    }
    if (_inRep) {
      _maxProgress = math.max(_maxProgress, p);
      if (p >= .95 && !_reached) {
        _reached = true;
        _formIssue = spec.formCheck?.call(m);
        if (_formIssue != null) {
          _faults = spec.formJoints;
        } else if ((_formIssue = _asymmetry(m)) != null) {
          _faults = _arms.toSet();
        }
      }
      if (p < _restAt) {
        _inRep = false;
        if (_reached &&
            _formIssue == null &&
            at != null &&
            _startedAt != null &&
            at.difference(_startedAt!) < _tooFast) {
          _formIssue = 'Çok hızlı, savurmadan kontrollü yap.';
        }
        if (_reached && _formIssue == null) {
          good++;
          _lastCue = good == 1 ? 'Doğru tekrar! Böyle devam.' : 'Doğru! $good tekrar.';
          _lastTone = CueTone.good;
        } else if (_reached) {
          partial++;
          _lastCue = _formIssue!;
          _lastTone = CueTone.warn;
        } else if (_maxProgress > .45) {
          partial++;
          _lastCue = spec.further;
          _lastTone = CueTone.warn;
        }
      }
    }

    String cue;
    CueTone tone;
    if (_inRep && _reached) {
      cue = _formIssue ?? spec.atBottom;
      tone = _formIssue == null ? CueTone.good : CueTone.warn;
    } else if (_lastCue.isNotEmpty) {
      cue = _lastCue;
      tone = _lastTone;
    } else {
      cue = spec.setup;
      tone = CueTone.info;
    }
    return RepState(good, partial, p, cue, tone, true, tone == CueTone.warn ? _faults : const {});
  }
}

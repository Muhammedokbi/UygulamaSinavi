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
  const RepState(this.good, this.partial, this.progress, this.cue, this.tone, this.bodyVisible);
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
  const TrackSpec({
    required this.exerciseId,
    required this.required,
    required this.setup,
    required this.further,
    required this.atBottom,
    required this.progress,
    this.formCheck,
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

final trackSpecs = <String, TrackSpec>{
  'airsquat': TrackSpec(
    exerciseId: 'airsquat',
    required: _legs,
    setup: 'Telefonu karşına koy, tüm vücudun görünsün. Dik dur ve başla.',
    further: 'Yarım tekrar: uyluklar yere paralel olana kadar in.',
    atBottom: 'Güzel derinlik, şimdi kalk!',
    progress: (m) => _lerpAngle(_knee(m), 165, 100),
    formCheck: _kneesCaving,
  ),
  'squat': TrackSpec(
    exerciseId: 'squat',
    required: _legs,
    setup: 'Telefonu karşına koy, tüm vücudun görünsün. Dik dur ve başla.',
    further: 'Yarım tekrar: uyluklar yere paralel olana kadar in.',
    atBottom: 'Güzel derinlik, şimdi kalk!',
    progress: (m) => _lerpAngle(_knee(m), 165, 100),
    formCheck: _kneesCaving,
  ),
  'lunge': TrackSpec(
    exerciseId: 'lunge',
    required: _legs,
    setup: 'Telefonu yanına koy, yandan görüneceğin şekilde dur.',
    further: 'Yarım tekrar: arka dizini yere yaklaştır.',
    atBottom: 'Tamam, şimdi geri it!',
    progress: (m) => _lerpAngle(_knee(m), 165, 105),
  ),
  'pushup': TrackSpec(
    exerciseId: 'pushup',
    required: [..._arms, J.lHip, J.rHip, J.lAnkle, J.rAnkle],
    setup: 'Telefonu yere, yanına koy; yandan görüneceğin şekilde şınav pozisyonuna geç.',
    further: 'Yarım tekrar: göğsünü yere daha çok yaklaştır.',
    atBottom: 'Çok iyi, şimdi it!',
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
  ),
  'ohp': TrackSpec(
    exerciseId: 'ohp',
    required: [..._arms, J.nose],
    setup: 'Karşıdan dur, eller omuz hizasında başla.',
    further: 'Yarım tekrar: kollarını başının üstünde tam aç.',
    atBottom: 'Kollar tam açık, kontrollü indir.',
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
  String _lastCue = '';
  CueTone _lastTone = CueTone.info;

  static const _startAt = .25; // bu ilerlemeyi geçince tekrar başladı sayılır
  static const _restAt = .12; // bunun altına dönünce tekrar bitti sayılır

  void reset() {
    good = partial = 0;
    _inRep = _reached = false;
    _maxProgress = 0;
    _formIssue = null;
    _lastCue = '';
  }

  RepState update(Map<J, Lm> m) {
    final visible = spec.required.every((j) => (m[j]?.likelihood ?? 0) > .5);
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
    }
    if (_inRep) {
      _maxProgress = math.max(_maxProgress, p);
      if (p >= .95 && !_reached) {
        _reached = true;
        _formIssue = spec.formCheck?.call(m);
      }
      if (p < _restAt) {
        _inRep = false;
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
    return RepState(good, partial, p, cue, tone, true);
  }
}

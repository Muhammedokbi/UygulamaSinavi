// Kameradan gelen vücut noktalarına (eller, dirsekler, dizler, ayaklar...)
// bakarak tekrarları sayar ve hareketin doğru yapılıp yapılmadığını söyler.
// Saf Dart: kameraya bağlı değil, test edilebilir.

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
  lIndex,
  rIndex,
  lFoot,
  rFoot,
}

/// Bir vücut noktası. [x], [y] görüntüdeki yeridir. [world] aynı noktanın metre
/// cinsinden üç boyutlu yeridir (x sağa, y aşağı, z derinliğe); yoksa null.
class Lm {
  final double x, y, likelihood;
  final (double, double, double)? world;
  const Lm(this.x, this.y, [this.likelihood = 1, this.world]);
}

double _angle(double ax, double ay, double az, double bx, double by, double bz) {
  final m = math.sqrt(ax * ax + ay * ay + az * az) * math.sqrt(bx * bx + by * by + bz * bz);
  if (m == 0) return 180;
  return math.acos(((ax * bx + ay * by + az * bz) / m).clamp(-1.0, 1.0)) * 180 / math.pi;
}

/// [b] ekleminin görüntüdeki açısı.
double angleAt(Lm a, Lm b, Lm c) =>
    _angle(a.x - b.x, a.y - b.y, 0, c.x - b.x, c.y - b.y, 0);

/// [b] ekleminin üç boyutlu açısı. Kameraya karşıdan durulduğunda bacak ve kalça
/// görüntüde kısalır; bu açı bundan etkilenmez.
double angle3At(Lm a, Lm b, Lm c) {
  final p = a.world, q = b.world, r = c.world;
  if (p == null || q == null || r == null) return angleAt(a, b, c);
  return _angle(p.$1 - q.$1, p.$2 - q.$2, p.$3 - q.$3, r.$1 - q.$1, r.$2 - q.$2, r.$3 - q.$3);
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

/// [measure] açısının dinlenmeden ([rest] sınırları içinde öğrenilir) hedefe gidişi.
class Range {
  final double Function(Map<J, Lm>) measure;
  final (double, double) rest;
  final double Function(double rest) goal;
  const Range(this.measure, this.rest, this.goal);

  double clamp(double a) => a.clamp(rest.$1, rest.$2);
  double progress(double angle, double from) =>
      angle.isNaN ? 0 : ((from - angle) / (from - goal(from))).clamp(0.0, 1.0);

  /// Açı, bilinen dinlenme noktasından hareketin tersine mi gitti?
  bool beyond(double angle, double from) =>
      goal(from) < from ? angle > from : angle < from;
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

  /// Sağ ve sol ayrı izlenir, çalışan taraf sayılır.
  final bool perSide;

  /// Başlangıç duruşu kişiden kişiye değişen hareketlerde (mekik, köprü...)
  /// ilerleme, kişinin kendi dinlenme açısından ölçülür.
  final Range? range;
  /// Tam noktadayken form kontrolü; sorun varsa uyarı döner.
  /// İkinci değer, tekrar başlamadan önceki duruştur.
  final String? Function(Map<J, Lm> m, Map<J, Lm> start)? formCheck;
  /// Yandan çekilen hareketler: tek tarafın görünmesi yeter.
  final bool side;
  /// Form hatasında kırmızı gösterilecek eklemler.
  final Set<J> formJoints;
  /// Sağ ve sol kolun birlikte çalışması beklenir.
  final bool symmetricArms;

  /// Tekrarın başladığı ve bittiği ilerleme.
  final (double, double) esik;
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
    this.range,
    this.perSide = false,
    this.esik = (.25, .12),
  });

  /// Tek kolla, tek bacakla ya da sırayla yapılan çeşitler.
  TrackSpec oneSided({bool form = true}) => TrackSpec(
        exerciseId: exerciseId,
        required: required,
        setup: setup,
        further: further,
        atBottom: atBottom,
        progress: progress,
        formCheck: form ? formCheck : null,
        formJoints: formJoints,
        side: true,
        perSide: true,
      );

  TrackSpec withoutForm() => TrackSpec(
        exerciseId: exerciseId,
        required: required,
        setup: setup,
        further: further,
        atBottom: atBottom,
        progress: progress,
        range: range,
        side: side,
        symmetricArms: symmetricArms,
      );
}

double _avgAngle(Map<J, Lm> m, J a1, J b1, J c1, J a2, J b2, J c2,
    [double Function(Lm, Lm, Lm) angle = angleAt]) {
  final l = [m[a1], m[b1], m[c1]], r = [m[a2], m[b2], m[c2]];
  bool ok(List<Lm?> s) => s.every((e) => e != null && e.likelihood > .5);
  final vals = <double>[
    if (ok(l)) angle(l[0]!, l[1]!, l[2]!),
    if (ok(r)) angle(r[0]!, r[1]!, r[2]!),
  ];
  if (vals.isEmpty) return double.nan;
  return vals.reduce((a, b) => a + b) / vals.length;
}

/// Açıyı "dinlenme" ve "aktif" değerleri arasında 0..1'e çevirir.
double _lerpAngle(double angle, double rest, double active) =>
    angle.isNaN ? 0 : ((rest - angle) / (rest - active)).clamp(0.0, 1.0);

// Kalça ve diz üç boyutlu, dirsek ve koltuk altı görüntüdeki açıyla ölçülür:
// gerçek hareket fotoğraflarında başlangıç ile bitişi en iyi bunlar ayırdı.
double _knee(Map<J, Lm> m) =>
    _avgAngle(m, J.lHip, J.lKnee, J.lAnkle, J.rHip, J.rKnee, J.rAnkle, angle3At);
double _elbow(Map<J, Lm> m) =>
    _avgAngle(m, J.lShoulder, J.lElbow, J.lWrist, J.rShoulder, J.rElbow, J.rWrist);

double _gap(Lm a, Lm b) {
  final p = a.world, q = b.world;
  if (p == null || q == null) return (a.x - b.x).abs();
  final x = p.$1 - q.$1, z = p.$3 - q.$3;
  return math.sqrt(x * x + z * z);
}

bool _seen(Map<J, Lm> m, List<J> js) => js.every((j) => (m[j]?.likelihood ?? 0) > .5);

String? _kneesCaving(Map<J, Lm> m, Map<J, Lm> start) {
  if (!_seen(m, const [J.lKnee, J.rKnee, J.lAnkle, J.rAnkle])) return null;
  return _gap(m[J.lKnee]!, m[J.rKnee]!) < _gap(m[J.lAnkle]!, m[J.rAnkle]!) * .75
      ? 'Dizlerin içe kapanıyor, dışa doğru it.'
      : null;
}

String? _squatForm(Map<J, Lm> m, Map<J, Lm> start) =>
    _kneesCaving(m, start) ??
    (_lean(m) > 60 ? 'Gövden çok öne düşüyor, göğsünü yukarıda tut.' : null);
const _legs = [J.lHip, J.rHip, J.lKnee, J.rKnee, J.lAnkle, J.rAnkle];
const _arms = [J.lShoulder, J.rShoulder, J.lElbow, J.rElbow, J.lWrist, J.rWrist];

const _torso = [J.lShoulder, J.rShoulder, J.lHip, J.rHip];
const _kneeJoints = {J.lKnee, J.rKnee, J.lAnkle, J.rAnkle};
const _hipJoints = {J.lShoulder, J.rShoulder, J.lHip, J.rHip};

double _hip(Map<J, Lm> m) =>
    _avgAngle(m, J.lShoulder, J.lHip, J.lKnee, J.rShoulder, J.rHip, J.rKnee, angle3At);
double _armpit(Map<J, Lm> m) =>
    _avgAngle(m, J.lHip, J.lShoulder, J.lElbow, J.rHip, J.rShoulder, J.rElbow);

/// Yandan bakışta kalça açısı.
double _hipSide(Map<J, Lm> m) =>
    _avgAngle(m, J.lShoulder, J.lHip, J.lKnee, J.rShoulder, J.rHip, J.rKnee);

/// Baş, kalça ve diz arasındaki açı: mekikte en çok baş ve omuz yol alır.
double _curlUp(Map<J, Lm> m) => _avgAngle(m, J.nose, J.lHip, J.lKnee, J.nose, J.rHip, J.rKnee);

/// Hamlede iki dizin de bükülmesi gerekir; daha düz olan diz ölçülür.
double _straighterKnee(Map<J, Lm> m) {
  double one(J h, J k, J a) =>
      _seen(m, [h, k, a]) ? angle3At(m[h]!, m[k]!, m[a]!) : double.nan;
  final l = one(J.lHip, J.lKnee, J.lAnkle), r = one(J.rHip, J.rKnee, J.rAnkle);
  return l.isNaN ? r : (r.isNaN ? l : math.max(l, r));
}

/// Açı büyüdükçe ilerleyen hareketler (kolu ya da kalçayı açma).
double _opening(double angle, double rest, double active) =>
    angle.isNaN ? 0 : ((angle - rest) / (active - rest)).clamp(0.0, 1.0);

/// Gövdenin dikeyden sapması (derece).
double _lean(Map<J, Lm> m) {
  for (final (s, h) in [(J.lShoulder, J.lHip), (J.rShoulder, J.rHip)]) {
    final a = m[s], b = m[h];
    if (a == null || b == null || a.likelihood < .5 || b.likelihood < .5) continue;
    final p = a.world, q = b.world;
    final dy = p != null && q != null ? q.$2 - p.$2 : b.y - a.y;
    return math.atan2(_gap(a, b), dy) * 180 / math.pi;
  }
  return 0;
}

/// Oturarak ya da yaslanarak yapılan çeşitler de var: duruşun kendisine değil,
/// tekrar sırasında ne kadar değiştiğine bakılır.
String? _swinging(Map<J, Lm> m, Map<J, Lm> start) => (_lean(m) - _lean(start)).abs() > 20
    ? 'Gövdeni sallama, sabit dur ve ağırlığı azalt.'
    : null;
String? _tooUpright(Map<J, Lm> m, Map<J, Lm> start) =>
    _lean(m) < 20 ? 'Kalçadan öne eğil, gövden dik kalıyor.' : null;

/// Eklem açısı tek başına bu hareketleri göstermiyor; kamera takibi açılmaz.
const _untracked = {
  'Alternate_Heel_Touchers', 'Flutter_Kicks', 'Scissor_Kick', 'Leg_Lift', 'Tuck_Crunch', //
  'Svend_Press', 'Rack_Delivery', 'Scapular_Pull-Up', 'Side_to_Side_Box_Shuffle', 'Box_Skip',
};
final _alternating =
    RegExp(r'Alternat|(One|Single)[-_]Arm|See-?saw|Cross_Body|Concentration|Single_Dumbbell|Low-Pulley', caseSensitive: false);

/// Gövde makineye ya da sehpaya dayalı, duruş uyarısı anlamsız kalır.
final _supported =
    RegExp(r'Machine|Smith|Hack|Preacher|Lying|Leverage|Sled|Seated_Good|Split|Stride');

/// Hareketin kamera tarifi; yoksa null (kamera takibi desteklenmiyor).
TrackSpec? trackSpecFor(String exerciseId, String pattern) {
  if (_untracked.contains(exerciseId)) return null;
  var s = trackSpecs[exerciseId] ?? trackSpecs[pattern];
  if (s == null) return null;
  if (s.exerciseId == 'crunch' && exerciseId.contains('Sit-Up')) s = trackSpecs['situp']!;
  if (_supported.hasMatch(exerciseId)) s = s.withoutForm();
  if (exerciseId.contains('Pistol')) return s.oneSided(form: false);
  if (s.required.contains(J.lElbow) && s.range == null && _alternating.hasMatch(exerciseId)) {
    return s.oneSided();
  }
  return s;
}

TrackSpec _spec(String id, List<J> need, String setup, String further, String done,
        double Function(Map<J, Lm>)? progress,
        {Range? range,
        String? Function(Map<J, Lm>, Map<J, Lm>)? form,
        Set<J> joints = const {},
        bool side = false,
        bool symmetric = false}) =>
    TrackSpec(
        exerciseId: id,
        required: need,
        setup: setup,
        further: 'Yarım tekrar: $further',
        atBottom: done,
        progress: progress ?? (m) => range!.progress(range.measure(m), range.rest.$2),
        range: range,
        formCheck: form,
        formJoints: joints,
        side: side,
        symmetricArms: symmetric);

const _sideView = 'Telefonu yanına koy, yandan tüm vücudun görünsün.';
const _frontView = 'Telefonu karşına koy, kolların ve gövden görünsün.';

final trackSpecs = <String, TrackSpec>{
  'dbsquat': _spec('dbsquat', _legs, 'Telefonu karşına koy, tüm vücudun görünsün.',
      'uyluklar yere paralel olana kadar in.', 'Güzel derinlik, şimdi kalk!',
      (m) => _lerpAngle(_knee(m), 155, 100), form: _squatForm, joints: _kneeJoints),
  'jump': _spec('jump', _legs, 'Telefonu karşına koy, sıçrayınca da kadrajda kal.',
      'daha çok çömel.', 'Şimdi sıçra!', (m) => _lerpAngle(_knee(m), 155, 115),
      form: _kneesCaving, joints: _kneeJoints),
  'deadlift': _spec('deadlift', [..._torso, J.lKnee, J.rKnee], _sideView,
      'kalçanı daha çok geriye gönder.', 'Şimdi kalçanı öne iterek doğrul!',
      (m) => _lerpAngle(_hip(m), 155, 105), side: true),
  'goodmorning': _spec('goodmorning', [..._torso, ..._legs], _sideView, 'biraz daha öne eğil.',
      'Şimdi doğrul!', (m) => _lerpAngle(_hip(m), 155, 110), side: true, form: (m, _) {
    final k = _knee(m);
    return !k.isNaN && k < 125 ? 'Dizlerini fazla büküyorsun, kalçadan eğil.' : null;
  }, joints: _kneeJoints),
  'swing': _spec('swing', [..._torso, J.lKnee, J.rKnee], _sideView,
      'kalçanı daha çok geriye gönder.', 'Kalçanı sertçe öne it!',
      (m) => _lerpAngle(_hip(m), 155, 115), side: true),
  'row': _spec('row', [..._arms, J.lHip, J.rHip], _sideView, 'dirseğini daha çok geriye çek.',
      'Kürek kemiklerini sık, yavaşça indir.', (m) => _lerpAngle(_elbow(m), 155, 100),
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
      (m) => _opening(_armpit(m), 25, 78), symmetric: true, form: (m, _) {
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
  'crunch': _spec('crunch', [J.nose, ..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'omuzlarını daha çok kaldır.',
      'Karnını sık, yavaşça in.', null,
      range: Range(_curlUp, (60, 170), (r) => r - 16), side: true),
  'situp': _spec('situp', [J.nose, ..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'gövdeni dizlerine kadar kaldır.',
      'Tam kalktın, yavaşça uzan.', null,
      range: Range(_curlUp, (90, 170), (r) => r - 55), side: true),
  'legraise': _spec('legraise', [..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'bacaklarını daha çok kaldır.',
      'Yavaşça indir, belin yerde kalsın.', null,
      range: Range(_hipSide, (90, 175), (r) => r - 45), side: true),
  'hangraise': _spec('hangraise', [..._torso, J.lKnee, J.rKnee], _sideView,
      'dizlerini daha yukarı çek.', 'Sallanmadan indir.', null,
      range: Range(_hipSide, (130, 175), (r) => r - 60), side: true),
  'bridge': _spec('bridge', [..._torso, J.lKnee, J.rKnee],
      'Telefonu yere, yanına koy; yandan görün.', 'kalçanı daha yukarı kaldır.',
      'Kalçanı sık, yavaşça indir.', null,
      range: Range(_hipSide, (90, 148), (r) => math.max(155, r + 12)), side: true),
  'thrust': _spec('thrust', [..._torso, J.lKnee, J.rKnee], _sideView,
      'kalçanı daha yukarı kaldır.', 'Kalçanı sık, yavaşça indir.',
      null,
      range: Range(_hipSide, (80, 125), (_) => 150), side: true),
  'airsquat': TrackSpec(
    exerciseId: 'airsquat',
    required: _legs,
    setup: 'Telefonu karşına koy, tüm vücudun görünsün. Dik dur ve başla.',
    further: 'Yarım tekrar: uyluklar yere paralel olana kadar in.',
    atBottom: 'Güzel derinlik, şimdi kalk!',
    progress: (m) => _lerpAngle(_knee(m), 155, 100),
    formCheck: _squatForm,
    formJoints: _kneeJoints,
  ),
  'squat': TrackSpec(
    exerciseId: 'squat',
    required: _legs,
    setup: 'Telefonu karşına koy, tüm vücudun görünsün. Dik dur ve başla.',
    further: 'Yarım tekrar: uyluklar yere paralel olana kadar in.',
    atBottom: 'Güzel derinlik, şimdi kalk!',
    progress: (m) => _lerpAngle(_knee(m), 155, 100),
    formCheck: _squatForm,
    formJoints: _kneeJoints,
  ),
  'lunge': TrackSpec(
    exerciseId: 'lunge',
    required: _legs,
    setup: 'Telefonu yanına koy, yandan görüneceğin şekilde dur.',
    further: 'Yarım tekrar: arka dizini yere yaklaştır.',
    atBottom: 'Tamam, şimdi geri it!',
    side: true,
    progress: (m) => _lerpAngle(_straighterKnee(m), 160, 112),
    range: Range(_straighterKnee, (135, 165), (_) => 112),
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
    formCheck: (m, _) {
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
    progress: (m) => _lerpAngle(_elbow(m), 150, 68),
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
      return a.isNaN ? 0 : ((a - 95) / (152 - 95)).clamp(0.0, 1.0);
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
    formCheck: (m, _) {
      final shoulderW = (m[J.lShoulder]!.x - m[J.rShoulder]!.x).abs();
      final feetW = (m[J.lAnkle]!.x - m[J.rAnkle]!.x).abs();
      return feetW < shoulderW * 1.2 ? 'Ayaklarını da omuz genişliğinden fazla aç.' : null;
    },
  ),
};

/// Kameranın bir hareketi izleyişi: tekrar sayan [RepCounter] ya da süre tutan sayaç.
abstract class Sayac {
  int get good;
  int get partial;
  String get setup;

  /// [good] tekrar değil saniyedir.
  bool get sureli => false;
  RepState update(Map<J, Lm> m, {DateTime? at});
}

class RepCounter extends Sayac {
  final TrackSpec spec;
  RepCounter(this.spec);

  @override
  String get setup => spec.setup;
  @override
  int good = 0;
  @override
  int partial = 0;
  bool _inRep = false;
  bool _reached = false;
  double _maxProgress = 0;
  String? _formIssue;
  Set<J> _faults = const {};
  DateTime? _startedAt;
  Map<J, Lm> _start = const {};
  int _badFrames = 0;
  double? _rest; // kişinin dinlenme açısı
  double _stillAngle = 0;
  DateTime? _stillSince;
  String _lastCue = '';
  CueTone _lastTone = CueTone.info;

  double get _startAt => spec.esik.$1; // bu ilerlemeyi geçince tekrar başladı sayılır
  double get _restAt => spec.esik.$2; // bunun altına dönünce tekrar bitti sayılır

  void reset() {
    good = partial = 0;
    _inRep = _reached = false;
    _maxProgress = 0;
    _formIssue = null;
    _faults = const {};
    _start = const {};
    _rest = null;
    _armedAt.clear();
    _stillSince = null;
    _badFrames = 0;
    _lastCue = '';
  }

  /// Tek karelik algılama hatası uyarıya dönüşmesin diye sorun üst üste görülmeli.
  static const _faultFrames = 3;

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

  /// Bu kadar kıpırdamadan duran biri yeni bir başlangıç duruşuna geçmiştir.
  static const _settled = Duration(milliseconds: 2500);

  /// Çalışan tarafı bulur: boşta duran kol hep aynı yerde kaldığı için sayılmaz,
  /// bir taraf ancak başlangıç duruşundan geçtikten sonra izlenir.
  final _armedAt = <String, DateTime?>{};
  static const _idle = Duration(seconds: 6);

  double _sideProgress(Map<J, Lm> m, DateTime? at) {
    var best = 0.0;
    for (final (own, far) in const [('l', 'r'), ('r', 'l')]) {
      final part = {
        for (final e in m.entries)
          if (e.key == J.nose || !e.key.name.startsWith(far)) e.key: e.value
      };
      if (!spec.required
          .where((j) => j != J.nose && j.name.startsWith(own))
          .every((j) => (part[j]?.likelihood ?? 0) > .5)) {
        continue;
      }
      final p = spec.progress(part);
      if (p <= _startAt) {
        _armedAt[own] = at;
      } else if (_armedAt.containsKey(own)) {
        final since = _armedAt[own];
        if (at != null && since != null && at.difference(since) > _idle) {
          _armedAt.remove(own);
        }
      }
      if (_armedAt.containsKey(own)) best = math.max(best, p);
    }
    return best;
  }

  double _progress(Map<J, Lm> m, DateTime? at) {
    if (spec.perSide) return _sideProgress(m, at);
    final r = spec.range;
    if (r == null) return spec.progress(m);
    final a = r.measure(m);
    if (a.isNaN) return 0;
    final still = _stillSince != null && (a - _stillAngle).abs() < 6;
    if (!still) {
      _stillAngle = a;
      _stillSince = at;
    } else if (at != null && at.difference(_stillSince!) > _settled) {
      _rest = r.clamp(a);
      _stillSince = at;
      _inRep = false;
    }
    if (_rest == null || r.beyond(a, _rest!)) _rest = r.clamp(a);
    return r.progress(a, _rest!);
  }

  String? _asymmetry(Map<J, Lm> m) {
    if (!spec.symmetricArms) return null;
    final l = angleAt(m[J.lShoulder]!, m[J.lElbow]!, m[J.lWrist]!);
    final r = angleAt(m[J.rShoulder]!, m[J.rElbow]!, m[J.rWrist]!);
    return (l - r).abs() > 35 ? 'Bir kolun geride kalıyor, ikisini birlikte çalıştır.' : null;
  }

  /// [at] verilirse tekrarın hızı da denetlenir.
  @override
  RepState update(Map<J, Lm> m, {DateTime? at}) {
    final visible = _visible(m);
    if (!visible) {
      return RepState(good, partial, 0,
          'Tüm vücudun kadrajda olsun, biraz geri çekil.', CueTone.warn, false);
    }
    final p = _progress(m, at);

    if (!_inRep && p <= (_startAt > .25 ? .1 : .25)) _start = m;
    if (!_inRep && p > _startAt) {
      if (_start.isEmpty) _start = m;
      _badFrames = 0;
      _inRep = true;
      _reached = false;
      _maxProgress = p;
      _formIssue = null;
      _faults = const {};
      _startedAt = at;
    }
    if (_inRep) {
      _maxProgress = math.max(_maxProgress, p);
      if (p >= .95) {
        _reached = true;
        final form = spec.formCheck?.call(m, _start);
        final issue = form ?? _asymmetry(m);
        _badFrames = issue == null ? 0 : _badFrames + 1;
        if (_badFrames >= _faultFrames && _formIssue == null) {
          _formIssue = issue;
          _faults = form != null ? spec.formJoints : _arms.toSet();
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
        } else if (_maxProgress > .4) {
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

import 'dart:math' as math;

import '../data/coach.dart';
import '../data/store.dart' show Exercise, WorkoutSet, exerciseById;

/// Listedeki bir hareket: kaç set, kaç tekrar (süreli harekette saniye), kaç kilo.
class PlanHareket {
  final Exercise hareket;
  final int set, tekrar;
  final double kg;
  const PlanHareket(this.hareket, this.set, this.tekrar, [this.kg = 0]);

  String get recete {
    final k = kg == kg.roundToDouble() ? '${kg.round()}' : '$kg'.replaceAll('.', ',');
    return '$set set × $tekrar${hareket.timed ? ' sn' : ''}${kg > 0 ? ', $k kg' : ''}';
  }
}

class PlanGunu {
  final DateTime gun;

  /// Günün bölgesi; dinlenme gününde ve geçmiş günlerde null.
  final String? odak;
  final List<PlanHareket> hareketler;

  /// O gün girilen setler, hareket başına.
  final Map<String, int> yapilan;
  const PlanGunu(this.gun, {this.odak, this.hareketler = const [], this.yapilan = const {}});

  int get yapilanSet => yapilan.values.fold(0, (a, b) => a + b);

  /// Listedeki hareketin setleri tamam mı?
  bool bitti(PlanHareket h) => (yapilan[h.hareket.id] ?? 0) >= h.set;
}

const planGunAdlari = ['Pazartesi', 'Salı', 'Çarşamba', 'Perşembe', 'Cuma', 'Cumartesi', 'Pazar'];

/// Bölge: evde ve salonda yapılacaklar. İlk ikisi hep listede kalır ki ilerleme
/// izlensin, sonrakiler haftadan haftaya değişir.
const _bolgeler = <(String, List<String>, List<String>)>[
  (
    'Bacak ve kalça',
    ['airsquat', 'lunge', 'bridge', 'Side_Leg_Raises', 'plank', 'Glute_Kickback'],
    ['squat', 'Leg_Press', 'Lying_Leg_Curls', 'Standing_Calf_Raises', 'Leg_Extensions', 'plank'],
  ),
  (
    'Göğüs ve kol',
    ['pushup', 'Body_Tricep_Press', 'climber', 'crunch', 'Incline_Push-Up', 'plank'],
    ['bench', 'ohp', 'Triceps_Pushdown', 'Dumbbell_Flyes', 'Side_Lateral_Raise', 'Leverage_Chest_Press'],
  ),
  (
    'Sırt ve karın',
    ['Superman', 'crunch', 'plank', 'Dead_Bug', 'bridge', 'Russian_Twist'],
    ['row', 'Wide-Grip_Lat_Pulldown', 'curl', 'crunch', 'Seated_Cable_Rows', 'Hyperextensions_Back_Extensions'],
  ),
  (
    'Tüm vücut',
    ['airsquat', 'pushup', 'jack', 'crunch', 'bridge', 'climber'],
    ['squat', 'bench', 'row', 'plank', 'curl', 'Side_Lateral_Raise'],
  ),
];

/// Ağrı yüzünden çıkan hareketlerin yerine geçebilecekler.
const _yedekler = (
  ['bridge', 'crunch', 'pushup', 'Superman', 'airsquat', 'plank', 'Dead_Bug', 'Side_Leg_Raises', 'Glute_Kickback'],
  ['Leverage_Chest_Press', 'Wide-Grip_Lat_Pulldown', 'Leg_Press', 'Seated_Cable_Rows', 'crunch', 'Side_Lateral_Raise', 'curl', 'Lying_Leg_Curls', 'bridge', 'Triceps_Pushdown'],
);

int _bolgeOf(String kas) => switch (kas) {
      'Bacak' || 'Kalça' => 0,
      'Göğüs' || 'Omuz' || 'Kol' => 1,
      'Sırt' || 'Karın' || 'Boyun' => 2,
      _ => 3,
    };

DateTime _gun(DateTime d) => DateTime(d.year, d.month, d.day);
DateTime _ekle(DateTime d, int n) => DateTime(d.year, d.month, d.day + n);

/// Bu haftanın (pazartesiden pazara) set listesi. Kayıtlardan her seferinde
/// yeniden hesaplanır: kaçan gün ileri kayar, yapılan bölge dinlenir, tekrarlar
/// son antrenmana göre artar. [kacin]: ağrı yüzünden yapılmayacak kalıplar.
/// Bugünün listesi, bugün girilen setlerle değişmez.
List<PlanGunu> haftalikPlan(BodyProfile p, List<WorkoutSet> sets, DateTime now,
    {Set<String> kacin = const {}}) {
  final bugun = _gun(now), pazartesi = _ekle(bugun, 1 - bugun.weekday);
  final gunler = <DateTime, List<WorkoutSet>>{};
  for (final s in sets) {
    (gunler[_gun(s.at)] ??= []).add(s);
  }
  final onceki = gunler.keys.where((d) => d.isBefore(bugun)).toList()..sort();

  // Haftada kaç gün: son iki haftanın temposuna göre 3, 4 ya da 5.
  final son = onceki.where((d) => d.isBefore(pazartesi) && !d.isBefore(_ekle(pazartesi, -14))).length;
  final siklik = son >= 8 ? 5 : son >= 5 ? 4 : 3;

  // Her bölgenin son çalışıldığı gün.
  final sonBolge = <int, DateTime>{};
  for (final d in onceki) {
    final say = <int, int>{};
    for (final s in gunler[d]!) {
      final b = _bolgeOf(exerciseById(s.exerciseId).muscle);
      say[b] = (say[b] ?? 0) + 1;
    }
    final enCok = say.values.reduce(math.max);
    for (final e in say.entries) {
      if (e.value * 2 >= enCok) sonBolge[e.key] = d;
    }
  }
  int siradaki() {
    final l = [0, 1, 2, 3];
    final eski = DateTime(2000);
    // Sıralama kararlı olsun diye eşitlikte bölge sırası kullanılır.
    l.sort((a, b) {
      final c = (sonBolge[a] ?? eski).compareTo(sonBolge[b] ?? eski);
      return c != 0 ? c : a - b;
    });
    return l.first;
  }

  var kalan = siklik - onceki.where((d) => !d.isBefore(pazartesi)).length;
  bool calisti(int geri) => gunler.containsKey(_ekle(bugun, -geri));
  var dun = calisti(1), evvelsi = calisti(2);
  final hafta = pazartesi.difference(DateTime(2024)).inDays ~/ 7;

  return [
    for (var i = 0; i < 7; i++)
      () {
        final d = _ekle(pazartesi, i);
        final yapilan = <String, int>{};
        for (final s in gunler[d] ?? const <WorkoutSet>[]) {
          yapilan[s.exerciseId] = (yapilan[s.exerciseId] ?? 0) + 1;
        }
        if (d.isBefore(bugun)) return PlanGunu(d, yapilan: yapilan);
        final gunKaldi = 7 - i;
        final calis = yapilan.isNotEmpty ||
            kalan > 0 && (kalan >= gunKaldi || (siklik == 5 ? !(dun && evvelsi) : !dun));
        evvelsi = dun;
        dun = calis;
        if (!calis) return PlanGunu(d, yapilan: yapilan);
        kalan--;
        final b = siradaki();
        sonBolge[b] = d;
        return PlanGunu(d,
            odak: _bolgeler[b].$1,
            yapilan: yapilan,
            hareketler: _sec(p, b, hafta, kacin)
                .map((e) => _recete(p, e, sets, bugun))
                .toList());
      }()
  ];
}

List<Exercise> _sec(BodyProfile p, int bolge, int hafta, Set<String> kacin) {
  final (_, ev, salon) = _bolgeler[bolge];
  final havuz = p.trainsAtHome ? ev : salon;
  final degisen = havuz.sublist(2);
  final sira = [
    ...havuz.take(2),
    for (var k = 0; k < degisen.length; k++) degisen[(k + hafta) % degisen.length],
    ...p.trainsAtHome ? _yedekler.$1 : _yedekler.$2,
  ];
  final out = <Exercise>[];
  for (final id in sira) {
    final e = exerciseById(id);
    if (out.length < 4 && e.id == id && !kacin.contains(e.pattern) && !out.contains(e)) out.add(e);
  }
  return out;
}

/// Son antrenmandaki sonuca göre bir adım ileri: önce tekrar, sonra ağırlık artar.
PlanHareket _recete(BodyProfile p, Exercise e, List<WorkoutSet> sets, DateTime bugun) {
  final hafif = p.bmi >= 30 || p.age >= 55, guc = p.goal == 'Güç' && !e.bodyweight;
  final adet = hafif ? 2 : guc ? 5 : 3;
  final eski = sets.where((s) => s.exerciseId == e.id && s.at.isBefore(bugun)).toList();
  if (eski.isEmpty) return PlanHareket(e, adet, e.timed ? (hafif ? 20 : 30) : guc ? 5 : hafif ? 8 : 10);
  final sonGun = eski.map((s) => _gun(s.at)).reduce((a, b) => a.isAfter(b) ? a : b);
  final son = eski.where((s) => _gun(s.at) == sonGun).toList();
  final kg = son.map((s) => s.weight).reduce(math.max);
  final tekrar = son.where((s) => s.weight == kg).map((s) => s.reps).reduce(math.min);
  if (e.timed) return PlanHareket(e, adet, (tekrar + 5).clamp(15, 60));
  if (kg == 0) return PlanHareket(e, adet, (tekrar + 1).clamp(5, 20));
  final tavan = guc ? 5 : 12;
  return tekrar >= tavan
      ? PlanHareket(e, adet, guc ? 5 : 8, kg + 2.5)
      : PlanHareket(e, adet, (tekrar + 1).clamp(3, tavan), kg);
}

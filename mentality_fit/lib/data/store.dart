import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'auth.dart';
import 'coach.dart';
export 'auth.dart' show AuthUser;
export 'coach.dart' show BodyProfile;

/// Basit JSON anahtar-değer kaydı; dosya Android'in uygulama klasöründe durur.
class _Prefs {
  final File? _file;
  final Map<String, dynamic> _data;
  _Prefs(this._file, this._data);

  static Future<_Prefs> open() async {
    try {
      final dir = await const MethodChannel('mentality_fit/storage')
          .invokeMethod<String>('filesDir');
      final file = File('$dir/mentality_fit.json');
      final data = await file.exists()
          ? jsonDecode(await file.readAsString()) as Map<String, dynamic>
          : <String, dynamic>{};
      return _Prefs(file, data);
    } catch (_) {
      return _Prefs(null, {}); // depolama yoksa (ör. test) bellekte çalış
    }
  }

  bool? getBool(String k) => _data[k] as bool?;
  String? getString(String k) => _data[k] as String?;
  Future<void> setBool(String k, bool v) => _set(k, v);
  Future<void> setString(String k, String v) => _set(k, v);
  Future<void> remove(String k) async {
    _data.remove(k);
    await _file?.writeAsString(jsonEncode(_data));
  }
  Future<void> _set(String k, Object v) async {
    _data[k] = v;
    await _file?.writeAsString(jsonEncode(_data));
  }
}

class Exercise {
  final String id;
  final String name;
  final String muscle;
  final IconData icon;
  final List<String> steps; // nasıl yapılır, sırayla
  final String tip;
  final bool bodyweight;
  final bool home; // ekipmansız, evde yapılabilir
  final bool timed; // tekrar yerine saniye
  const Exercise(this.id, this.name, this.muscle, this.icon,
      {required this.steps,
      required this.tip,
      this.bodyweight = false,
      this.home = false,
      this.timed = false});
}

List<Exercise> get homeExercises => exerciseCatalog.where((e) => e.home).toList();
List<Exercise> get gymExercises => exerciseCatalog.where((e) => !e.home).toList();

const exerciseCatalog = <Exercise>[
  Exercise('ohp', 'Omuz Press', 'Omuz', Icons.sports_martial_arts, steps: [
    'Barı köprücük kemiğinin hemen üstünde, avuçlar omuz genişliğinde tut.',
    'Karnını sık, kalçanı kilitle ve barı düz bir çizgide yukarı it.',
    'Bar başının üstünden geçince başını hafifçe öne al, kolları tam aç.',
    'Kontrollü şekilde omuz hizasına indir.',
  ], tip: 'Belini geriye bükme; zorlanıyorsan ağırlığı düşür.'),
  Exercise('bench', 'Bench Press', 'Göğüs', Icons.fitness_center, steps: [
    'Sehpaya uzan, gözlerin barın altında olsun, ayakların yere bassın.',
    'Kürek kemiklerini birbirine yaklaştırıp sehpaya bastır.',
    'Barı göğsünün alt kısmına kontrollü indir, dirsekler 45 derece.',
    'Göğsünden iterek barı başlangıç noktasına kaldır.',
  ], tip: 'Ağır setlerde mutlaka bir yardımcı (spotter) kullan.'),
  Exercise('squat', 'Squat', 'Bacak', Icons.accessibility_new, steps: [
    'Barı üst sırtına yerleştir, ayaklar omuz genişliğinde.',
    'Nefes al, karnını sık ve kalçanı geriye doğru göndererek çömel.',
    'Uyluklar yere paralel olana kadar in, dizler ayak uçlarını takip etsin.',
    'Topuklarından iterek ayağa kalk.',
  ], tip: 'Dizlerin içe kapanmasın, göğsün dik kalsın.'),
  Exercise('deadlift', 'Deadlift', 'Sırt', Icons.sports_gymnastics, steps: [
    'Bar ayak ortanın üstünde olsun, kalça genişliğinde dur.',
    'Eğil ve barı omuz genişliğinde kavra, sırtın düz kalsın.',
    'Bacaklarınla yeri iterek barı bacaklarına yakın kaldır.',
    'Tepede kalçanı kilitle, aynı yoldan kontrollü indir.',
  ], tip: 'Sırtın yuvarlanıyorsa set biter; ağırlığı azalt.'),
  Exercise('row', 'Barbell Row', 'Sırt', Icons.rowing, steps: [
    'Dizler hafif bükük, gövden 45 derece öne eğik dursun.',
    'Barı kollar düz şekilde sarkıt.',
    'Dirseklerini geriye çekerek barı karnına doğru çek.',
    'Kürek kemiklerini sık, sonra kontrollü indir.',
  ], tip: 'Gövdeni sallayıp momentum kullanma.'),
  Exercise('curl', 'Biceps Curl', 'Kol', Icons.sports_handball, steps: [
    'Dambılları avuçlar öne bakacak şekilde tut.',
    'Dirseklerini gövdene sabitle.',
    'Dambılı omzuna doğru kıvırarak kaldır.',
    'Yavaşça indir, kolu tam aç.',
  ], tip: 'Dirsekler öne kaçarsa omuz çalışmaya başlar.'),
  Exercise('pullup', 'Barfiks', 'Sırt', Icons.sports_kabaddi, steps: [
    'Barı omuzdan biraz geniş, avuçlar öne bakacak şekilde tut.',
    'Omuzlarını aşağı çek, karnını sık.',
    'Çeneni barın üstüne çıkarana kadar kendini çek.',
    'Kollar tam açılana kadar kontrollü in.',
  ], tip: 'Yapamıyorsan lastik bant ile destek al.', bodyweight: true),
  Exercise('pushup', 'Şınav', 'Göğüs', Icons.directions_run, steps: [
    'Eller omuz genişliğinde, vücut baştan topuğa düz bir çizgi.',
    'Dirsekleri 45 derece açarak göğsünü yere yaklaştır.',
    'Göğsün yere değmeden hemen önce dur.',
    'Avuçlarınla yeri iterek yukarı çık.',
  ], tip: 'Kalçan düşmesin; zorlanırsan dizlerin üstünde yap.', bodyweight: true, home: true),
  Exercise('airsquat', 'Ağırlıksız Squat', 'Bacak', Icons.accessibility_new, steps: [
    'Ayaklar omuz genişliğinde, ayak uçları hafif dışa dönük dursun.',
    'Kollarını öne uzatarak kalçanı geriye gönder ve çömel.',
    'Uyluklar yere paralel olana kadar in.',
    'Topuklarından iterek kalk, tepede kalçanı sık.',
  ], tip: 'Topukların yerden kalkmasın.', bodyweight: true, home: true),
  Exercise('lunge', 'Lunge', 'Bacak', Icons.directions_walk, steps: [
    'Dik dur, ellerini beline koy.',
    'Bir adım öne at, iki dizini de 90 derece bük.',
    'Arka dizin yere değmeden hemen önce dur.',
    'Öndeki topuğunla iterek başlangıca dön, bacak değiştir.',
  ], tip: 'Öndeki dizin ayak ucunu geçmesin.', bodyweight: true, home: true),
  Exercise('bridge', 'Kalça Köprüsü', 'Kalça', Icons.airline_seat_flat, steps: [
    'Sırtüstü uzan, dizlerini bük, ayakların yere bassın.',
    'Kalçanı sıkarak yukarı kaldır.',
    'Tepede omuzdan dizine düz bir çizgi oluşsun, 1 saniye bekle.',
    'Kontrollü şekilde indir.',
  ], tip: 'Belinle değil kalçanla it.', bodyweight: true, home: true),
  Exercise('plank', 'Plank', 'Karın', Icons.horizontal_rule, steps: [
    'Dirseklerini omuzlarının altına koy, ayak uçlarına yüklen.',
    'Vücudun baştan topuğa düz bir çizgi olsun.',
    'Karnını ve kalçanı sık, nefes almaya devam et.',
    'Süre bitene kadar bu pozisyonda kal.',
  ], tip: 'Kalçan yukarı kalkmasın, aşağı da düşmesin.', bodyweight: true, home: true, timed: true),
  Exercise('crunch', 'Mekik', 'Karın', Icons.airline_seat_recline_extra, steps: [
    'Sırtüstü uzan, dizlerini bük.',
    'Ellerini şakaklarına koy, çeneni göğsünden uzak tut.',
    'Karnını sıkarak omuzlarını yerden kaldır.',
    'Yavaşça geri in.',
  ], tip: 'Boynunu ellerinle çekme.', bodyweight: true, home: true),
  Exercise('jack', 'Jumping Jack', 'Tüm vücut', Icons.sports_handball, steps: [
    'Ayaklar bitişik, kollar yanda dur.',
    'Zıplayarak ayaklarını aç, kollarını başının üstüne kaldır.',
    'Tekrar zıplayarak başlangıç pozisyonuna dön.',
    'Ritmini bozmadan devam et.',
  ], tip: 'Dizlerin hafif bükük konsun.', bodyweight: true, home: true, timed: true),
  Exercise('climber', 'Mountain Climber', 'Tüm vücut', Icons.terrain, steps: [
    'Şınav pozisyonuna geç, eller omuzlarının altında.',
    'Bir dizini göğsüne doğru çek.',
    'Hızla bacak değiştir, koşar gibi devam et.',
    'Kalçanı sabit ve alçak tut.',
  ], tip: 'Hızdan önce düzgün form gelir.', bodyweight: true, home: true, timed: true),
];

Exercise exerciseById(String id) =>
    exerciseCatalog.firstWhere((e) => e.id == id, orElse: () => exerciseCatalog.first);

class WorkoutSet {
  final String exerciseId;
  final double weight;
  final int reps;
  final DateTime at;
  WorkoutSet(this.exerciseId, this.weight, this.reps, this.at);

  Map<String, dynamic> toJson() =>
      {'e': exerciseId, 'w': weight, 'r': reps, 't': at.millisecondsSinceEpoch};
  factory WorkoutSet.fromJson(Map<String, dynamic> j) => WorkoutSet(
      j['e'] as String, (j['w'] as num).toDouble(), j['r'] as int,
      DateTime.fromMillisecondsSinceEpoch(j['t'] as int));
}

class UserProfile {
  String name;
  String goal;
  UserProfile({this.name = 'Sporcu', this.goal = 'Kas kazanmak'});
}

/// Uygulamanın tek durum deposu: profil, antrenman setleri, seri ve XP.
class AppStore extends ChangeNotifier {
  static const xpPerSet = 10;
  static const dailyGoalSets = 5;

  late _Prefs _prefs;
  bool onboarded = false;
  UserProfile profile = UserProfile();
  final List<WorkoutSet> sets = [];

  /// Giriş yapan kullanıcı. null ise misafir: setler sadece bu oturumda kalır.
  AuthUser? user;
  bool signingIn = false;
  bool _askedToSignIn = false;

  bool get isGuest => user == null;

  /// "Sizi biraz tanıyalım" bilgileri (boy, kilo...). Cihazda saklanır.
  BodyProfile? body;

  Future<void> saveBody(BodyProfile b) async {
    body = b;
    profile = UserProfile(name: b.name, goal: b.goal);
    await _prefs.setString('body', jsonEncode(b.toJson()));
    await _prefs.setString('name', b.name);
    await _prefs.setString('goal', b.goal);
    notifyListeners();
  }

  /// Dün çalışılan bölgeler (koç bugün bunları dinlendirir).
  Set<String> get yesterdayMuscles {
    final y = _day(DateTime.now().subtract(const Duration(days: 1)));
    return sets
        .where((s) => _day(s.at) == y)
        .map((s) => exerciseById(s.exerciseId).muscle)
        .toSet();
  }

  /// Misafir ilk setini girdiğinde bir kez "Google ile giriş yap" sorulur.
  bool get shouldAskToSignIn => isGuest && !_askedToSignIn;
  void markAskedToSignIn() => _askedToSignIn = true;

  Future<void> load() async {
    _prefs = await _Prefs.open();
    onboarded = _prefs.getBool('onboarded') ?? false;
    profile = UserProfile(
      name: _prefs.getString('name') ?? 'Sporcu',
      goal: _prefs.getString('goal') ?? 'Kas kazanmak',
    );
    final b = _prefs.getString('body');
    if (b != null) body = BodyProfile.fromJson(jsonDecode(b) as Map<String, dynamic>);
    final u = _prefs.getString('user');
    if (u != null) {
      user = AuthUser.fromJson(jsonDecode(u) as Map<String, dynamic>);
      final raw = _prefs.getString('sets');
      if (raw != null) {
        sets.addAll((jsonDecode(raw) as List)
            .map((e) => WorkoutSet.fromJson(e as Map<String, dynamic>)));
      }
    }
  }

  /// Her değişiklikte ana ekran widget'ını da güncelle.
  @override
  void notifyListeners() {
    super.notifyListeners();
    pushWidget();
  }

  static int _epochDay(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  Future<void> pushWidget() async {
    try {
      final last = sets.isEmpty
          ? -1 << 40
          : _epochDay(sets.map((s) => s.at).reduce((a, b) => a.isAfter(b) ? a : b));
      await const MethodChannel('mentality_fit/widget').invokeMethod('update', {
        'streak': streak,
        'lastWorkoutDay': last,
        'todaySets': todaySets.length,
        'goal': dailyGoalSets,
        'level': level,
        'xp': xp,
        'name': profile.name == 'Sporcu' ? '' : profile.name.split(' ').first,
      });
    } catch (_) {
      // widget yoksa (ör. testler) sessizce geç
    }
  }

  Future<bool> signInWithGoogle() async {
    signingIn = true;
    notifyListeners();
    try {
      final u = await authService.signInWithGoogle(suggestedName: profile.name);
      if (u == null) return false;
      user = u;
      await _prefs.setString('user', jsonEncode(u.toJson()));
      await _save(); // misafirken girilen setler de kaydedilir
      return true;
    } finally {
      signingIn = false;
      notifyListeners();
    }
  }

  Future<void> signOut() async {
    await authService.signOut();
    user = null;
    _askedToSignIn = false;
    sets.clear();
    await _prefs.remove('user');
    await _prefs.remove('sets');
    notifyListeners();
  }

  Future<void> completeOnboarding(String name, String goal) async {
    profile = UserProfile(name: name.trim().isEmpty ? 'Sporcu' : name.trim(), goal: goal);
    onboarded = true;
    await _prefs.setBool('onboarded', true);
    await _prefs.setString('name', profile.name);
    await _prefs.setString('goal', profile.goal);
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    onboarded = false;
    await _prefs.setBool('onboarded', false);
    notifyListeners();
  }

  Future<void> addSet(WorkoutSet s) async {
    sets.add(s);
    await _save();
    notifyListeners();
  }

  Future<void> removeSet(WorkoutSet s) async {
    sets.remove(s);
    await _save();
    notifyListeners();
  }

  Future<void> _save() async {
    if (isGuest) return; // misafir verisi kalıcı değil
    await _prefs.setString('sets', jsonEncode(sets.map((e) => e.toJson()).toList()));
  }

  List<WorkoutSet> setsFor(String exerciseId) =>
      sets.where((s) => s.exerciseId == exerciseId).toList().reversed.toList();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  List<WorkoutSet> get todaySets {
    final t = _day(DateTime.now());
    return sets.where((s) => _day(s.at) == t).toList().reversed.toList();
  }

  int get xp => sets.length * xpPerSet;
  int get level => xp ~/ 100 + 1;
  double get levelProgress => (xp % 100) / 100;
  double get dailyProgress => (todaySets.length / dailyGoalSets).clamp(0, 1).toDouble();

  /// Arka arkaya en az bir set girilen gün sayısı (bugün veya dünden geriye).
  int get streak {
    final days = sets.map((s) => _day(s.at)).toSet();
    var cursor = _day(DateTime.now());
    if (!days.contains(cursor)) cursor = cursor.subtract(const Duration(days: 1));
    var count = 0;
    while (days.contains(cursor)) {
      count++;
      cursor = cursor.subtract(const Duration(days: 1));
    }
    return count;
  }

  /// Son 7 günden hangilerinde antrenman yapıldı (eskiden yeniye).
  List<bool> get last7Days {
    final days = sets.map((s) => _day(s.at)).toSet();
    final today = _day(DateTime.now());
    return List.generate(7, (i) => days.contains(today.subtract(Duration(days: 6 - i))));
  }

  double bestWeight(String exerciseId) => sets
      .where((s) => s.exerciseId == exerciseId)
      .fold(0.0, (m, s) => s.weight > m ? s.weight : m);

  double get totalVolume => sets.fold(0.0, (v, s) => v + s.weight * s.reps);
}

/// Basit erişim: widget ağacında depoyu taşıyan InheritedNotifier.
class StoreScope extends InheritedNotifier<AppStore> {
  const StoreScope({super.key, required AppStore store, required super.child})
      : super(notifier: store);
  static AppStore of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<StoreScope>()!.notifier!;
}

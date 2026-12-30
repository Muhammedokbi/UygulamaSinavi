import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../theme.dart' show MFColors;
import '../kamera/besin.dart';
import '../kamera/fis.dart' show Alisveris;
import 'accounts.dart';
import 'coach.dart';
import 'movement_guides.dart';
import 'sohbet.dart';
import 'topluluk.dart';
import '../hareket/bilgi.dart';
import '../koc/haftalik.dart';
import '../koc/oneri.dart' show agriBolgesi;
import '../kopru/spor_oyun.dart';
import '../oyun/esya.dart';
import '../oyun/pet_view.dart' show PetLook;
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

  Directory? get dir => _file?.parent;

  Object? operator [](String k) => _data[k];
  bool? getBool(String k) => _data[k] as bool?;
  String? getString(String k) => _data[k] as String?;

  /// Verilen anahtarları birlikte yazar; null değer anahtarı siler.
  Future<void> put(Map<String, Object?> values) {
    values.forEach((k, v) => v == null ? _data.remove(k) : _data[k] = v);
    final text = jsonEncode(_data);
    // Yazmalar sıraya girer; yarım kalan yazma eski dosyayı bozmaz.
    return _pending = _pending.then((_) async {
      final f = _file;
      if (f == null) return;
      final tmp = File('${f.path}.tmp');
      await tmp.writeAsString(text, flush: true);
      await tmp.rename(f.path);
    }).catchError((Object e) => debugPrint('Kayıt yazılamadı: $e'));
  }

  Future<void> _pending = Future.value();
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
  final String? _pattern; // figür ve kamera kalıbı
  final String? gear; // 'b' halter, 'd' dambıl, '' yok; null: figürün kendi ekipmanı
  final String equipment;
  final String level;
  const Exercise(this.id, this.name, this.muscle, this.icon,
      {required this.steps,
      required this.tip,
      this.bodyweight = false,
      this.home = false,
      this.timed = false,
      this._pattern,
      this.gear,
      this.equipment = '',
      this.level = ''});

  String get pattern => _pattern ?? id;

  /// Kalıbın Türkçe adı, ör. "Yana açış".
  String get kind =>
      movementGuides[pattern]?.title ??
      _basics.where((e) => e.id == pattern).firstOrNull?.name ??
      '';

  factory Exercise.fromCatalog(Map<String, dynamic> j) {
    final p = j['p'] as String;
    final guide = movementGuides[p];
    final basic = _basics.where((e) => e.id == p).firstOrNull;
    return Exercise(j['id'] as String, j['n'] as String, j['m'] as String, Icons.fitness_center,
        steps: guide?.steps ?? basic!.steps,
        tip: guide?.tip ?? basic!.tip,
        bodyweight: j['b'] == 1,
        home: j['h'] == 1,
        timed: j['t'] == 1,
        pattern: p,
        gear: j['g'] as String,
        equipment: j['e'] as String,
        level: j['l'] as String);
  }
}

/// Büyük hareket listesini (assets/egzersiz) kataloğa ekler.
Future<void> loadExerciseCatalog() async {
  await karakterleriYukle();
  if (exerciseCatalog.length > _basics.length) return;
  final raw = jsonDecode(await rootBundle.loadString('assets/egzersiz/hareketler.json')) as List;
  exerciseCatalog.addAll(raw.map((e) => Exercise.fromCatalog(e as Map<String, dynamic>)));
  _byId = {for (final e in exerciseCatalog) e.id: e};
}

/// Kataloğun kas grupları, listedeki sırayla.
List<String> musclesOf(List<Exercise> l) => {for (final e in l) e.muscle}.toList();

List<Exercise> get homeExercises => exerciseCatalog.where((e) => e.home).toList();
List<Exercise> get gymExercises => exerciseCatalog.where((e) => !e.home).toList();

final exerciseCatalog = <Exercise>[..._basics];

const _basics = <Exercise>[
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

var _byId = {for (final e in _basics) e.id: e};
Exercise exerciseById(String id) => _byId[id] ?? _basics.first;

class WorkoutSet {
  final String exerciseId;
  final double weight;
  final int reps;
  final DateTime at;

  /// Kamerada tekrar yerine süre tutulduysa [reps] saniyedir.
  final bool sure;
  WorkoutSet(this.exerciseId, this.weight, this.reps, this.at, {this.sure = false});

  Map<String, dynamic> toJson() =>
      {'e': exerciseId, 'w': weight, 'r': reps, 't': at.millisecondsSinceEpoch, if (sure) 's': true};
  factory WorkoutSet.fromJson(Map<String, dynamic> j) => WorkoutSet(
      j['e'] as String, (j['w'] as num).toDouble(), j['r'] as int,
      DateTime.fromMillisecondsSinceEpoch(j['t'] as int),
      sure: j['s'] == true);
}

class UserProfile {
  String name;
  String goal;
  UserProfile({this.name = 'Sporcu', this.goal = 'Kas kazanmak'});
}

/// Güne eklenen yemek (Yemek bölümünden gelir).
class MealEntry {
  final String name;
  final int kcal;
  final int protein;
  final DateTime at;
  const MealEntry(this.name, this.kcal, this.protein, this.at);
  Map<String, dynamic> toJson() =>
      {'n': name, 'k': kcal, 'p': protein, 't': at.millisecondsSinceEpoch};
  factory MealEntry.fromJson(Map<String, dynamic> j) => MealEntry(j['n'] as String, j['k'] as int,
      j['p'] as int, DateTime.fromMillisecondsSinceEpoch(j['t'] as int));
}

class WeightEntry {
  final double kg;
  final DateTime at;
  const WeightEntry(this.kg, this.at);
  Map<String, dynamic> toJson() => {'k': kg, 't': at.millisecondsSinceEpoch};
  factory WeightEntry.fromJson(Map<String, dynamic> j) => WeightEntry(
      (j['k'] as num).toDouble(), DateTime.fromMillisecondsSinceEpoch(j['t'] as int));
}

/// Uygulamanın tek durum deposu: hesap, profil, setler, su, yemek ve kilo.
/// Her şey cihazda saklanır. Hesapların kayıtları birbirinden ayrıdır.
class AppStore extends ChangeNotifier {
  static const xpPerSet = 10;
  static const xpPerMeal = 5;
  static const dailyGoalSets = 5;
  static const glassMl = 250;
  static const _guest = 'misafir';
  static const _perUser = ['name', 'goal', 'body', 'sets', 'water', 'meals', 'weights', 'photo', 'posts', 'liste', 'sohbet', 'kocNotu', 'arena', 'agri', 'alisveris', 'urunler', 'ornek'];

  _Prefs _prefs = _Prefs(null, {});
  bool onboarded = false;

  /// Öğreticisi gösterilmiş bölümler.
  Set<String> seenGuides = {};
  UserProfile profile = UserProfile();
  final List<WorkoutSet> sets = [];
  final List<MealEntry> meals = [];
  final List<WeightEntry> weights = [];

  /// Profil fotoğrafı (küçültülmüş JPEG); yoksa null.
  Uint8List? photo;

  /// Medya bölümündeki paylaşımlar, eskiden yeniye.
  final List<Post> posts = [];

  /// Sıralamada görünmeye onay verildiyse seçilen ülkenin kodu, yoksa null.
  /// Onay yalnızca bu telefondaki liste içindir; liste internete açılırsa yeniden sorulmalı.
  String? listCountry;

  /// Okutulup kaydedilen fişler, eskiden yeniye.
  final List<Alisveris> alisverisler = [];

  /// Barkoduyla bilinen ürünler: internetten bulunan ya da etiketinden girilen.
  final Map<String, Besin> urunler = {};

  /// Medya'daki örnek kişi ve paylaşımlar gösterilsin mi.
  bool ornekGoster = true;
  final Set<String> ornekBegeni = {};

  /// Örnek paylaşımların altına ve örnek sohbetlere yazılanlar; kimseye gitmez.
  final Map<String, List<PostReply>> ornekYazi = {};

  /// Koçla sohbet, eskiden yeniye.
  final List<KocMesaji> chat = [];

  /// Kullanıcının koça kendisi hakkında söyledikleri; her satır ayrı bilgi.
  String coachNote = '';

  /// Oyun bölümünün kazançları. Arena XP'si spor seviyesine eklenmez.
  int arenaCoins = 0, arenaXp = 0, arenaWins = 0;

  /// Dükkandan alınanlar, takılı olanlar ve sıradaki maçlar için iksirler.
  final Set<String> arenaOwned = {}, arenaWorn = {};
  final Map<String, int> arenaIksir = {};

  /// Oyun bölümü son açıldığında ejderhanın kuvveti, enerjisi, dayanıklılığı, seviyesi.
  List<int>? arenaSeen;

  /// Fotoğraf seçilirken Android uygulamayı kapattıysa geri alınan medya fotoğrafları.
  List<Uint8List> draftPhotos = [];

  /// Gün (yyyy-aa-gg) başına bardak sayısı.
  final Map<String, int> water = {};
  bool waterReminder = false;

  List<LocalAccount> _accounts = [];
  String? _session; // hesap kimliği, 'misafir' ya da null (giriş yapılmadı)

  bool get signedIn => _session != null;
  bool get isGuest => _session == _guest;
  bool get hasAccounts => _accounts.isNotEmpty;
  LocalAccount? get account => _accounts.where((a) => a.id == _session).firstOrNull;

  /// Yemek bölümünün hesaba özel kayıtları için ek; misafirde boş.
  String get ownerId => account?.id ?? '';

  // Misafir kayıtları eski sürümün anahtarlarını kullanır, böylece veri kaybolmaz.
  String _k(String k, [String? session]) {
    final s = session ?? _session;
    return s == null || s == _guest ? k : '$s.$k';
  }

  /// "Sizi biraz tanıyalım" bilgileri (boy, kilo...).
  BodyProfile? body;

  Future<void> saveBody(BodyProfile b) async {
    final changed = body?.weightKg != b.weightKg || weights.isEmpty;
    body = b;
    profile = UserProfile(name: b.name, goal: b.goal);
    if (changed) _logWeight(b.weightKg);
    await _prefs.put({
      _k('body'): jsonEncode(b.toJson()),
      _k('name'): b.name,
      _k('goal'): b.goal,
      _k('weights'): _encode(weights.map((e) => e.toJson())),
    });
    notifyListeners();
  }

  void _logWeight(double kg) {
    final now = DateTime.now();
    weights.removeWhere((w) => _day(w.at) == _day(now) && weights.length > 1);
    weights.add(WeightEntry(kg, now));
  }

  Future<void> addWeight(double kg) => saveBody(body!.withWeight(kg));

  /// İlk kayıttan bu yana değişim; eksi değer verilen kilodur.
  double get weightChange => weights.length < 2 ? 0 : weights.last.kg - weights.first.kg;

  // ---------------- Haftalık liste ve ağrılar ----------------

  static const _agriGun = 3;

  /// Söylenen ağrılar (bölge -> gün); üç gün boyunca o hareketler listeye girmez.
  final Map<String, int> _agri = {};

  Set<String> get agrilar {
    final bugun = _epochDay(DateTime.now());
    return {for (final e in _agri.entries) if (bugun - e.value < _agriGun) e.key};
  }

  /// Ağrı yüzünden yapılmayacak hareket kalıpları.
  Set<String> get kacinilan => {for (final a in agrilar) ...?agriBolgesi(a)?.kacin};

  Future<void> agriYaz({Set<String> var_ = const {}, Set<String> gecen = const {}}) async {
    _agri.removeWhere((k, _) => gecen.contains(k));
    for (final a in var_) {
      _agri[a] = _epochDay(DateTime.now());
    }
    notifyListeners();
    await _prefs.put({_k('agri'): _agri.isEmpty ? null : jsonEncode(_agri)});
  }

  /// Bu haftanın set listesi; boy ve kilo girilmediyse null.
  List<PlanGunu>? get haftalik =>
      body == null ? null : haftalikPlan(body!, sets, DateTime.now(), kacin: kacinilan);

  PlanGunu? get bugununPlani => haftalik?[DateTime.now().weekday - 1];

  Future<void> load() async {
    _prefs = await _Prefs.open();
    onboarded = _prefs.getBool('onboarded') ?? false;
    MFColors.dark = _prefs.getBool('dark') ?? false;
    seenGuides = {...?(_prefs['ogretici'] as List?)?.cast<String>()};
    final raw = _prefs.getString('accounts');
    if (raw != null) {
      _accounts = (jsonDecode(raw) as List)
          .map((e) => LocalAccount.fromJson(e as Map<String, dynamic>))
          .toList();
    }
    final s = _prefs.getString('session');
    _session = s == _guest || _accounts.any((a) => a.id == s) ? s : null;
    _loadUser();
    await pullWater();
  }

  void _loadUser() {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) {
      final raw = _prefs.getString(_k(key));
      if (raw == null || !signedIn) return [];
      return (jsonDecode(raw) as List).map((e) => f(e as Map<String, dynamic>)).toList();
    }

    profile = UserProfile(
      name: _prefs.getString(_k('name')) ?? 'Sporcu',
      goal: _prefs.getString(_k('goal')) ?? 'Kas kazanmak',
    );
    final b = signedIn ? _prefs.getString(_k('body')) : null;
    body = b == null ? null : BodyProfile.fromJson(jsonDecode(b) as Map<String, dynamic>);
    sets
      ..clear()
      ..addAll(list('sets', WorkoutSet.fromJson));
    meals
      ..clear()
      ..addAll(list('meals', MealEntry.fromJson));
    weights
      ..clear()
      ..addAll(list('weights', WeightEntry.fromJson));
    if (weights.isEmpty && body != null) weights.add(WeightEntry(body!.weightKg, DateTime.now()));
    final w = signedIn ? _prefs.getString(_k('water')) : null;
    water
      ..clear()
      ..addAll(w == null ? {} : Map<String, int>.from(jsonDecode(w) as Map));
    posts
      ..clear()
      ..addAll(list('posts', Post.fromJson));
    listCountry = signedIn ? _prefs.getString(_k('liste')) : null;
    final o = signedIn ? _prefs.getString(_k('ornek')) : null;
    final oj = o == null ? const <String, dynamic>{} : jsonDecode(o) as Map<String, dynamic>;
    ornekGoster = oj['g'] as bool? ?? true;
    ornekBegeni
      ..clear()
      ..addAll((oj['b'] as List? ?? const []).cast<String>());
    ornekYazi
      ..clear()
      ..addAll({
        for (final e in (oj['y'] as Map? ?? const {}).entries)
          e.key as String: [
            for (final r in e.value as List) PostReply.fromJson(r as Map<String, dynamic>)
          ]
      });
    alisverisler
      ..clear()
      ..addAll(list('alisveris', Alisveris.fromJson));
    final u = signedIn ? _prefs.getString(_k('urunler')) : null;
    urunler
      ..clear()
      ..addAll({
        for (final e in (u == null ? const {} : jsonDecode(u) as Map).entries)
          e.key as String: Besin.fromJson(e.value as Map<String, dynamic>)
      });
    chat
      ..clear()
      ..addAll(list('sohbet', KocMesaji.fromJson));
    final arena = signedIn ? _prefs.getString(_k('arena')) : null;
    final a = arena == null ? const <String, dynamic>{} : jsonDecode(arena) as Map<String, dynamic>;
    arenaCoins = a['c'] as int? ?? 0;
    arenaXp = a['x'] as int? ?? 0;
    arenaWins = a['w'] as int? ?? 0;
    arenaIksir
      ..clear()
      ..addAll((a['i'] as Map? ?? const {}).cast<String, int>());
    arenaOwned
      ..clear()
      ..addAll((a['o'] as List? ?? const []).cast<String>());
    arenaWorn
      ..clear()
      ..addAll((a['t'] as List? ?? const []).cast<String>());
    arenaSeen = (a['g'] as List?)?.cast<int>();
    final ag = signedIn ? _prefs.getString(_k('agri')) : null;
    _agri
      ..clear()
      ..addAll(ag == null ? {} : Map<String, int>.from(jsonDecode(ag) as Map));
    coachNote = (signedIn ? _prefs.getString(_k('kocNotu')) : null) ?? '';
    draftPhotos = [];
    photo = null;
    unawaited(_loadPhoto());
    waterReminder = signedIn && (_prefs.getBool('waterReminder') ?? false);
  }

  Future<void> _loadPhoto() async {
    final name = signedIn ? _prefs.getString(_k('photo')) : null;
    final dir = _prefs.dir;
    if (name == null || dir == null) return;
    try {
      final bytes = await File('${dir.path}/$name').readAsBytes();
      // Okunurken hesap ya da fotoğraf değişmiş olabilir.
      if (_prefs.getString(_k('photo')) != name) return;
      photo = bytes;
      notifyListeners();
    } on FileSystemException catch (e) {
      debugPrint('Profil fotoğrafı okunamadı: $e');
    }
  }

  /// Fotoğrafı uygulamanın kendi klasörüne koyar; null fotoğrafı kaldırır.
  Future<void> setPhoto(Uint8List? bytes) async {
    final dir = _prefs.dir, old = _prefs.getString(_k('photo'));
    String? name;
    if (bytes != null && dir != null) {
      name = 'profil_${DateTime.now().microsecondsSinceEpoch}.jpg';
      await File('${dir.path}/$name').writeAsBytes(bytes, flush: true);
    }
    photo = bytes;
    await _prefs.put({_k('photo'): name});
    notifyListeners();
    if (dir != null && old != null) {
      try {
        await File('${dir.path}/$old').delete();
      } on FileSystemException {
        // zaten silinmiş
      }
    }
  }

  /// Açılan fotoğraf seçicinin neresi için olduğu ('profil' ya da 'medya').
  bool get pickingForMedia => _prefs.getString('fotoYeri') == 'medya';
  bool get pickingForScan => _prefs.getString('fotoYeri') == 'tarama';
  Future<void> markPicking({bool media = false, bool scan = false}) =>
      _prefs.put({'fotoYeri': scan ? 'tarama' : media ? 'medya' : 'profil'});

  // ---------------- Medya ve Liste ----------------

  Future<void> setListCountry(String? code) async {
    listCountry = code;
    await _prefs.put({_k('liste'): code});
    notifyListeners();
  }

  /// Paylaşımın fotoğrafları; dosya sistemi yoksa boş (bkz. [Post.bytes]).
  List<File> postFiles(Post p) {
    final dir = _prefs.dir;
    return dir == null ? const [] : [for (final f in p.files) File('${dir.path}/$f')];
  }

  Future<List<Uint8List>> postBytes(Post p) async =>
      [...p.bytes, for (final f in postFiles(p)) await f.readAsBytes()];

  Future<Post> addPost(
      {String text = '',
      List<Uint8List> photos = const [],
      List<(String, String)> stats = const [],
      List<String> dates = const [],
      String tag = '',
      String credit = '',
      String exercise = '',
      DateTime? quoted}) async {
    // Kayıtta milisaniye tutulur; paylaşım açılıp kapanınca da aynı zamanla bulunmalı.
    final now = DateTime.fromMillisecondsSinceEpoch(DateTime.now().millisecondsSinceEpoch);
    final dir = _prefs.dir;
    final files = <String>[];
    if (dir != null) {
      try {
        for (final (i, bytes) in photos.indexed) {
          files.add('medya_${now.microsecondsSinceEpoch}_$i.jpg');
          await File('${dir.path}/${files.last}').writeAsBytes(bytes, flush: true);
        }
      } catch (_) {
        await _deleteFiles(dir, files); // yer bittiyse yarım dosya bırakma
        rethrow;
      }
    }
    final post = Post(
        at: now,
        text: text.trim(),
        files: files,
        bytes: dir == null ? photos : const [],
        stats: stats,
        dates: dates,
        tag: tag,
        credit: credit,
        exercise: exercise,
        quoted: quoted);
    posts.add(post);
    draftPhotos = [];
    await _savePosts();
    return post;
  }

  /// [p] ile aynı zamanlı paylaşımın yerine geçer.
  Future<void> updatePost(Post p) async {
    final i = posts.indexWhere((x) => x.at == p.at);
    if (i < 0) return;
    posts[i] = p;
    await _savePosts();
  }

  Future<void> setOrnekGoster(bool on) {
    ornekGoster = on;
    return _saveOrnek();
  }

  Future<void> begenOrnek(String id) {
    if (!ornekBegeni.remove(id)) ornekBegeni.add(id);
    return _saveOrnek();
  }

  Future<void> yazOrnek(String yer, String text) {
    (ornekYazi[yer] ??= []).add(PostReply(DateTime.now(), text));
    return _saveOrnek();
  }

  Future<void> silOrnek(String yer, PostReply r) {
    ornekYazi[yer]?.remove(r);
    return _saveOrnek();
  }

  Future<void> _saveOrnek() async {
    await _prefs.put({
      _k('ornek'): jsonEncode({
        'g': ornekGoster,
        'b': ornekBegeni.toList(),
        'y': {
          for (final e in ornekYazi.entries) e.key: [for (final r in e.value) r.toJson()]
        },
      })
    });
    notifyListeners();
  }

  Post? postAt(DateTime at) => posts.where((p) => p.at == at).firstOrNull;

  /// Profilin üstüne sabitler; sabitliyse kaldırır.
  Future<void> pinPost(Post p) async {
    for (final (i, x) in posts.indexed) {
      final pin = x.at == p.at && !p.pinned;
      if (x.pinned != pin) posts[i] = x.copyWith(pinned: pin);
    }
    await _savePosts();
  }

  /// Medyada adın altında görünen kullanıcı adı.
  String get handle => '@${account?.username ?? 'misafir'}';

  Future<void> removePost(Post p) async {
    posts.removeWhere((x) => x.at == p.at);
    await _savePosts();
    final dir = _prefs.dir;
    if (dir != null) await _deleteFiles(dir, p.files);
  }

  static Future<void> _deleteFiles(Directory dir, List<String> names) async {
    for (final n in names) {
      try {
        await File('${dir.path}/$n').delete();
      } on FileSystemException {
        // zaten yok
      }
    }
  }

  void setDraftPhotos(List<Uint8List> photos) {
    draftPhotos = photos;
    notifyListeners();
  }

  /// O gün bilinen kilo: o güne kadarki son kayıt, yoksa ilk kayıt.
  double? weightOn(DateTime d) {
    if (weights.isEmpty) return null;
    final day = _day(d);
    return (weights.where((w) => !_day(w.at).isAfter(day)).lastOrNull ?? weights.first).kg;
  }

  Future<void> _savePosts() async {
    await _prefs.put({_k('posts'): _encode(posts.map((e) => e.toJson()))});
    notifyListeners();
  }

  // ---------------- Kamera ----------------

  Future<void> addAlisveris(Alisveris a) async {
    alisverisler
      ..add(a)
      ..sort((x, y) => x.at.compareTo(y.at));
    await _saveAlisveris();
  }

  Future<void> removeAlisveris(Alisveris a) async {
    alisverisler.remove(a);
    await _saveAlisveris();
  }

  Future<void> _saveAlisveris() async {
    await _prefs.put({_k('alisveris'): _encode(alisverisler.map((e) => e.toJson()))});
    notifyListeners();
  }

  /// Bu ayki fişlerin toplamı, kuruş.
  int get buAyMarket {
    final n = DateTime.now();
    return alisverisler
        .where((a) => a.at.year == n.year && a.at.month == n.month)
        .fold(0, (t, a) => t + a.toplam);
  }

  Future<void> saveUrun(String gtin, Besin b) async {
    urunler[gtin] = b;
    await _prefs.put(
        {_k('urunler'): jsonEncode({for (final e in urunler.entries) e.key: e.value.toJson()})});
    notifyListeners();
  }

  // ---------------- Oyun ----------------

  Future<void> addArenaResult({required bool won, required int coins, required int xp}) async {
    arenaCoins += coins;
    arenaXp += xp;
    if (won) arenaWins++;
    await _saveArena();
  }

  List<Esya> get takilan => [for (final id in arenaWorn) ?esyaBul(id)];

  /// Altın yetmezse ya da eşya zaten varsa bir şey yapmaz. Yeni eşya hemen takılır.
  Future<void> esyaAl(Esya e) async {
    if (arenaCoins < e.fiyat || arenaOwned.contains(e.id)) return;
    arenaCoins -= e.fiyat;
    if (e.tur == EsyaTuru.iksir) {
      arenaIksir[e.id] = (arenaIksir[e.id] ?? 0) + 1;
      await _saveArena();
    } else {
      arenaOwned.add(e.id);
      await esyaTak(e);
    }
  }

  /// Takar ya da takılıysa çıkarır; her türden tek eşya takılır.
  Future<void> esyaTak(Esya e) async {
    if (!arenaOwned.contains(e.id)) return;
    final takili = arenaWorn.contains(e.id);
    arenaWorn.removeWhere((id) => esyaBul(id)?.tur == e.tur);
    if (!takili) arenaWorn.add(e.id);
    await _saveArena();
  }

  /// Sıradaki maçta içilecekler; her çeşitten bir tane.
  List<Esya> get iksirler => [for (final id in arenaIksir.keys) ?esyaBul(id)];

  Future<void> iksirKullan() async {
    if (arenaIksir.isEmpty) return;
    arenaIksir
      ..updateAll((_, n) => n - 1)
      ..removeWhere((_, n) => n <= 0);
    await _saveArena();
  }

  Future<void> ejderhaGoruldu(List<int> degerler) async {
    arenaSeen = degerler;
    await _saveArena();
  }

  Future<void> _saveArena() async {
    notifyListeners();
    await _prefs.put({
      _k('arena'): jsonEncode({
        'c': arenaCoins,
        'x': arenaXp,
        'w': arenaWins,
        'i': arenaIksir,
        'o': arenaOwned.toList(),
        't': arenaWorn.toList(),
        'g': arenaSeen,
      })
    });
  }

  // ---------------- Koç ----------------

  static const _maxChat = 60;

  Future<void> addChat(KocMesaji m) async {
    chat.add(m);
    if (chat.length > _maxChat) chat.removeRange(0, chat.length - _maxChat);
    notifyListeners();
    await _prefs.put({_k('sohbet'): _encode(chat.map((e) => e.toJson()))});
  }

  Future<void> clearChat() async {
    chat.clear();
    notifyListeners();
    await _prefs.put({_k('sohbet'): null});
  }

  Future<void> setCoachNote(String text) async {
    coachNote = text.trim();
    notifyListeners();
    await _prefs.put({_k('kocNotu'): coachNote.isEmpty ? null : coachNote});
  }

  // ---------------- Tema ----------------

  Future<void> setDark(bool on) async {
    if (MFColors.dark == on) return;
    MFColors.dark = on;
    await _prefs.put({'dark': on});
    notifyListeners();
    // Renkler InheritedWidget'tan gelmiyor, açık olan bütün ekranlar yeniden çizilir.
    void redraw(Element e) {
      e.markNeedsBuild();
      e.visitChildren(redraw);
    }

    WidgetsBinding.instance.rootElement?.visitChildren(redraw);
  }

  // ---------------- Hesap ----------------

  /// Hata varsa Türkçe açıklama döner, yoksa null.
  /// [onCarry]: misafir kayıtları hesaba taşınırken, ekran yenilenmeden önce çalışır.
  Future<String?> register(String username, String password,
      {Future<void> Function(String accountId)? onCarry}) async {
    final u = username.trim();
    if (u.length < 3) return 'Kullanıcı adı en az 3 harf olsun.';
    if (password.length < 6) return 'Şifre en az 6 karakter olsun.';
    if (_find(u) != null) return 'Bu kullanıcı adı bu cihazda zaten var.';
    final a = LocalAccount.create(u, password);
    final carry = isGuest || (!signedIn && _accounts.isEmpty);
    _accounts = [..._accounts, a];
    _session = a.id;
    await _prefs.put({
      'accounts': jsonEncode(_accounts.map((e) => e.toJson()).toList()),
      'session': a.id,
      'user': null, // eski sürümün deneme girişi
      // Misafirken girilenler yeni hesaba taşınır.
      if (carry)
        for (final k in _perUser) ...{_k(k): _prefs[k], k: null},
    });
    if (carry) await onCarry?.call(a.id);
    _loadUser();
    notifyListeners();
    return null;
  }

  Future<String?> signIn(String username, String password) async {
    final a = _find(username.trim());
    if (a == null || !a.accepts(password)) return 'Kullanıcı adı ya da şifre yanlış.';
    await _open(a.id);
    return null;
  }

  Future<void> continueAsGuest() => _open(_guest);

  /// Çıkışta kayıtlar silinmez, hesaba yeniden girince geri gelir.
  Future<void> signOut() => _open(null);

  Future<void> _open(String? session) async {
    _session = session;
    await _prefs.put({'session': session});
    _loadUser();
    notifyListeners();
  }

  LocalAccount? _find(String username) => _accounts
      .where((a) => a.username.toLowerCase() == username.toLowerCase())
      .firstOrNull;

  // ---------------- Widget ve hatırlatma ----------------

  /// Her değişiklikte ana ekran widget'larını da güncelle.
  @override
  void notifyListeners() {
    super.notifyListeners();
    pushWidget();
  }

  static const _widget = MethodChannel('mentality_fit/widget');

  static int _epochDay(DateTime d) =>
      DateTime.utc(d.year, d.month, d.day).millisecondsSinceEpoch ~/ 86400000;

  Future<void> pushWidget() async {
    try {
      final last = sets.isEmpty
          ? -1 << 40
          : _epochDay(sets.map((s) => s.at).reduce((a, b) => a.isAfter(b) ? a : b));
      final now = DateTime.now();
      await _widget.invokeMethod('update', {
        'streak': streak,
        'lastWorkoutDay': last,
        'todaySets': todaySets.length,
        'goal': dailyGoalSets,
        'level': level,
        'xp': xp,
        'name': profile.name == 'Sporcu' ? '' : profile.name.split(' ').first,
        'signedIn': signedIn,
        'dark': MFColors.dark,
        'water': waterToday,
        'waterGoal': waterGoal,
        'weekDays': weekWorkouts,
        'weekStart': _epochDay(now) - (now.weekday - 1),
        'kg': weights.isEmpty ? 0.0 : weights.last.kg,
        'kgChange': weightChange,
        'kcal': kcalToday,
        'kcalGoal': targets?.calories ?? 0,
        'protein': proteinToday,
        'proteinGoal': targets?.proteinGrams ?? 0,
        // Takvim, liste ve ejderha widget'ları.
        'days': {for (final s in sets) _epochDay(s.at)}
            .where((d) => _epochDay(now) - d < 40)
            .join(','),
        'plan': jsonEncode({
          for (final g in haftalik ?? const <PlanGunu>[])
            if (!g.gun.isBefore(_day(now)))
              '${_epochDay(g.gun)}': {
                'o': g.odak,
                'h': [
                  for (final h in g.hareketler) [h.hareket.name, h.recete, g.bitti(h)]
                ],
              }
        }),
        'pet': jsonEncode([
          for (final (ad, suzgec) in PetLook(takilan).ham) [ad, suzgec]
        ]),
        'petNote': '${evreOf(level).ad}, seviye $level',
        'petStats': (() {
          final p = kusan(petOf(this), takilan);
          return 'Kuvvet ${p.strength}, enerji ${p.energy}, dayanıklılık ${p.endurance}';
        })(),
      });
    } catch (_) {
      // widget yoksa (ör. testler) sessizce geç
    }
  }

  /// Uygulama kapalıyken widget'tan ya da bildirimden eklenen bardakları alır.
  Future<void> pullWater() async {
    if (!signedIn) return;
    try {
      final m = await _widget.invokeMapMethod<String, int>('takeWater');
      if (m == null || m.isEmpty) return;
      m.forEach((day, n) => water[day] = (water[day] ?? 0) + n);
      await _saveWater();
      notifyListeners();
    } catch (_) {}
  }

  void refresh() => notifyListeners();

  /// false: bildirim izni verilmedi.
  Future<bool> setWaterReminder(bool on) async {
    var ok = false;
    try {
      ok = await _widget.invokeMethod<bool>('reminder', on) ?? false;
    } catch (_) {}
    waterReminder = on && ok;
    await _prefs.put({'waterReminder': waterReminder});
    notifyListeners();
    return ok || !on;
  }

  /// Antrenman bildiriminin gün içindeki dakikası; null kapalı.
  int? get workoutReminder => _prefs['workoutReminder'] as int?;

  /// İlk girişte bir kez sorulur (home_shell.dart).
  bool get workoutReminderAsked => _prefs.getBool('workoutReminderAsked') ?? false;

  /// false: bildirim izni verilmedi.
  Future<bool> setWorkoutReminder(int? minute) async {
    await _prefs.put({'workoutReminderAsked': true});
    var ok = false;
    try {
      ok = await _widget.invokeMethod<bool>('workoutReminder', minute ?? -1) ?? false;
    } catch (_) {}
    await _prefs.put({'workoutReminder': ok ? minute : null});
    notifyListeners();
    return ok || minute == null;
  }

  // ---------------- Su, yemek, set ----------------

  static String dayKey(DateTime d) =>
      '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  DailyTargets? get targets => body == null ? null : DailyTargets.of(body!);
  int get waterToday => water[dayKey(DateTime.now())] ?? 0;
  int get waterGoal =>
      targets == null ? 8 : (targets!.waterLiters * 1000 / glassMl).round().clamp(4, 20);

  Future<void> addWater(int glasses) async {
    final k = dayKey(DateTime.now());
    water[k] = ((water[k] ?? 0) + glasses).clamp(0, 40);
    await _saveWater();
    notifyListeners();
  }

  Future<void> _saveWater() => _prefs.put({_k('water'): jsonEncode(water)});

  List<MealEntry> get todayMeals {
    final t = _day(DateTime.now());
    return meals.where((m) => _day(m.at) == t).toList();
  }

  int get kcalToday => todayMeals.fold(0, (s, m) => s + m.kcal);
  int get proteinToday => todayMeals.fold(0, (s, m) => s + m.protein);

  Future<void> addMeal(MealEntry m) async {
    meals.add(m);
    await _saveMeals();
  }

  Future<void> removeMeal(MealEntry m) async {
    meals.remove(m);
    await _saveMeals();
  }

  Future<void> _saveMeals() async {
    await _prefs.put({_k('meals'): _encode(meals.map((e) => e.toJson()))});
    notifyListeners();
  }

  static String _encode(Iterable<Map<String, dynamic>> l) => jsonEncode(l.toList());

  Future<void> completeOnboarding() async {
    onboarded = true;
    await _prefs.put({'onboarded': true});
    notifyListeners();
  }

  Future<void> resetOnboarding() async {
    onboarded = false;
    seenGuides = {};
    await _prefs.put({'onboarded': false, 'ogretici': null});
    notifyListeners();
  }

  Future<void> markGuideSeen(String section) {
    seenGuides.add(section);
    return _prefs.put({'ogretici': seenGuides.toList()});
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

  Future<void> _save() => _prefs.put({_k('sets'): _encode(sets.map((e) => e.toJson()))});

  List<WorkoutSet> setsFor(String exerciseId) =>
      sets.where((s) => s.exerciseId == exerciseId).toList().reversed.toList();

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  List<WorkoutSet> get todaySets {
    final t = _day(DateTime.now());
    return sets.where((s) => _day(s.at) == t).toList().reversed.toList();
  }

  int get xp => sets.length * xpPerSet + meals.length * xpPerMeal;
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

  /// Arka arkaya günlük su hedefinin tutulduğu gün sayısı (bugün veya dünden geriye).
  int get waterStreak {
    bool full(DateTime d) => (water[dayKey(d)] ?? 0) >= waterGoal;
    final now = DateTime.now();
    var back = full(now) ? 0 : 1, count = 0;
    while (full(DateTime(now.year, now.month, now.day - back))) {
      count++;
      back++;
    }
    return count;
  }

  /// Son 7 günden hangilerinde antrenman yapıldı (eskiden yeniye).
  List<bool> get last7Days {
    final days = sets.map((s) => _day(s.at)).toSet();
    final today = _day(DateTime.now());
    return List.generate(7, (i) => days.contains(today.subtract(Duration(days: 6 - i))));
  }

  /// Bu hafta (pazartesiden bugüne) antrenman yapılan gün sayısı.
  /// Bugüne kadar set girilen gün sayısı; seri bozulsa da azalmaz.
  int get workoutDays => sets.map((s) => _day(s.at)).toSet().length;

  /// Su hedefinin tutturulduğu gün sayısı. Hedef kiloyla değiştiği için en çok 8 bardak aranır.
  int get waterDays => water.values.where((v) => v >= math.min(8, waterGoal)).length;

  int get weekWorkouts {
    final now = _day(DateTime.now());
    final start = DateTime(now.year, now.month, now.day - (now.weekday - 1));
    return sets.map((s) => _day(s.at)).where((d) => !d.isBefore(start)).toSet().length;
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

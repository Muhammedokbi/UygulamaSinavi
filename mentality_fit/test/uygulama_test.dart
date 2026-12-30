import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mentality_fit/data/accounts.dart';
import 'package:mentality_fit/data/rep_counter.dart';
import 'package:mentality_fit/data/store.dart';
import 'package:mentality_fit/hareket/bilgi.dart';
import 'package:mentality_fit/data/topluluk.dart';
import 'package:mentality_fit/kopru/spor_yemek.dart';
import 'package:mentality_fit/main.dart';
import 'package:mentality_fit/screens/exercise_screen.dart';
import 'package:mentality_fit/tarif_kutusu/models.dart' as tk;
import 'package:mentality_fit/tarif_kutusu/store.dart' as tks;
import 'package:mentality_fit/tarif_kutusu/tarif_kutusu.dart' as tkui;
import 'package:mentality_fit/theme.dart';
import 'package:mentality_fit/widgets/exercise_animation.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _body = BodyProfile(
    name: 'Deneme Sporcu',
    heightCm: 180,
    weightKg: 80,
    age: 30,
    sex: 'Erkek',
    goal: 'Yağ yakmak',
    trainsAtHome: true);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final messenger = TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late Directory dir;

  setUpAll(loadExerciseCatalog);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    dir = Directory.systemTemp.createTempSync('mf');
    messenger.setMockMethodCallHandler(
        const MethodChannel('mentality_fit/storage'), (_) async => dir.path);
  });
  tearDown(() => dir.deleteSync(recursive: true));

  Future<AppStore> open() async {
    final s = AppStore();
    await s.load();
    return s;
  }

  test('Katalog: kimlikler benzersiz, her hareketin figürü ve anlatımı var', () {
    expect(exerciseCatalog.length, greaterThan(800));
    expect(exerciseCatalog.map((e) => e.id).toSet().length, exerciseCatalog.length);
    expect(homeExercises.length, greaterThan(100));
    expect(gymExercises.length, greaterThan(300));
    for (final e in exerciseCatalog) {
      expect(karakterOf(e), isNotNull, reason: '${e.id} ${e.pattern}');
      expect(e.steps.length, greaterThanOrEqualTo(3), reason: e.id);
    }
  });

  test('Hesap: kayıtlar kapanıp açılınca kalır, hesaplar karışmaz, şifre düz yazılmaz',
      () async {
    var s = await open();
    await s.continueAsGuest();
    await s.saveBody(_body);
    await s.addSet(WorkoutSet('squat', 60, 8, DateTime.now()));
    await s.addWater(3);

    var moved = '';
    expect(await s.register('ali', '123'), isNotNull);
    expect(await s.register('ali', 'gizli123', onCarry: (id) async => moved = id), isNull);
    expect(moved, s.ownerId);
    expect(s.sets.length, 1); // misafir kaydı taşındı
    await s.addMeal(MealEntry('Çorba', 200, 10, DateTime.now()));
    await s.addWeight(78.5);

    s = await open();
    expect(s.account!.username, 'ali');
    expect((s.sets.length, s.waterToday, s.kcalToday), (1, 3, 200));
    expect(s.weights.last.kg, 78.5);
    expect(s.body!.weightKg, 78.5);
    expect(s.xp, 15);

    await s.signOut();
    expect(s.sets, isEmpty);
    expect(await s.register('ALI', 'baska123'), isNotNull);
    expect(await s.register('veli', 'baska123'), isNull);
    expect(s.sets, isEmpty);
    expect(s.body, isNull);
    await s.signOut();
    expect(await s.signIn('ali', 'yanlis'), isNotNull);
    expect(await s.signIn('ali', 'gizli123'), isNull);
    expect(s.sets.length, 1);

    final raw = File('${dir.path}/mentality_fit.json').readAsStringSync();
    expect(raw, isNot(contains('gizli123')));
  });

  test('Profil fotoğrafı hesaba özel saklanır, değişince eskisi silinir', () async {
    List<String> files() => [
          for (final f in dir.listSync())
            if (f.path.contains('profil_')) f.path
        ];
    var s = await open();
    await s.register('ali', 'gizli123');
    await s.setPhoto(Uint8List.fromList([1, 2, 3]));
    await s.setPhoto(Uint8List.fromList([4, 5]));
    expect(files().length, 1);

    s = await open();
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(s.photo, [4, 5]);
    await s.signOut();
    expect(s.photo, isNull);
    await s.register('veli', 'baska123');
    expect(s.photo, isNull);
    await s.signIn('ali', 'gizli123');
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(s.photo, [4, 5]);
    await s.setPhoto(null);
    expect(files(), isEmpty);
  });

  test('Açık temayla başlar, karanlık tema seçimi kalır', () async {
    addTearDown(() => MFColors.dark = false);
    var s = await open();
    expect(MFColors.dark, isFalse);
    await s.setDark(true);
    MFColors.dark = false;
    s = await open();
    expect(MFColors.dark, isTrue);
    expect(MFColors.bg, const Color(0xFF000000));
  });

  test('PBKDF2 bilinen değerle aynı', () {
    // Python hashlib.pbkdf2_hmac('sha256', b'password', b'salt', 2)
    const a = LocalAccount('x', 'x', 'c2FsdA==', 'rk0Mla9rRtMtCt/5KPBt0CowP47zwlHf1uLYWpVHTEM=', 2);
    expect(a.accepts('password'), isTrue);
    expect(a.accepts('Password'), isFalse);
  });

  test('Bu hafta sayısı günleri sayar, geçen haftayı saymaz', () {
    final s = AppStore();
    final now = DateTime.now();
    s.sets.addAll([
      WorkoutSet('squat', 60, 8, now),
      WorkoutSet('squat', 60, 8, now),
      WorkoutSet('squat', 60, 8, now.subtract(const Duration(days: 8))),
    ]);
    expect(s.weekWorkouts, 1);
  });

  test("Widget'tan eklenen su kayda geçer", () async {
    const channel = MethodChannel('mentality_fit/widget');
    messenger.setMockMethodCallHandler(channel,
        (c) async => c.method == 'takeWater' ? {AppStore.dayKey(DateTime.now()): 2} : null);
    addTearDown(() => messenger.setMockMethodCallHandler(channel, null));
    final s = AppStore();
    await s.continueAsGuest();
    await s.pullWater();
    expect(s.waterToday, 2);
  });

  group('Kamera kontrolü', () {
    Map<J, Lm> arms(double deg, {double rightDeg = -1, bool onlyLeft = false}) {
      // Omuz (0,0), dirsek (0,1); bilek dirsekte verilen açıyı yapar.
      Lm wrist(double x, double d) =>
          Lm(x + math.sin(d * math.pi / 180), 1 - math.cos(d * math.pi / 180), 1);
      final r = rightDeg < 0 ? deg : rightDeg;
      return {
        J.lShoulder: const Lm(0, 0, 1),
        J.lElbow: const Lm(0, 1, 1),
        J.lWrist: wrist(0, deg),
        J.lHip: const Lm(0, 2, 1),
        J.rShoulder: Lm(1, 0, onlyLeft ? 0 : 1),
        J.rElbow: Lm(1, 1, onlyLeft ? 0 : 1),
        J.rWrist: onlyLeft ? const Lm(1, 2, 0) : wrist(1, r),
        J.rHip: Lm(1, 2, onlyLeft ? 0 : 1),
      };
    }

    RepState run(RepCounter c, List<Map<J, Lm>> frames, {int ms = 200}) {
      var t = DateTime(2026);
      late RepState s;
      for (final f in frames) {
        for (var i = 0; i < 6; i++) {
          s = c.update(f, at: t = t.add(Duration(milliseconds: ms)));
        }
      }
      return s;
    }

    test('Doğru çekiş sayılır', () {
      final s = run(RepCounter(trackSpecs['pulldown']!), [arms(170), arms(50), arms(170)]);
      expect((s.good, s.partial), (1, 0));
    });
    test('Yarım çekiş yanlış sayılır', () {
      final s = run(RepCounter(trackSpecs['pulldown']!), [arms(170), arms(110), arms(170)]);
      expect((s.good, s.partial), (0, 1));
    });
    test('Bir kol geride kalırsa yanlış sayılır ve kol kırmızı gösterilir', () {
      final c = RepCounter(trackSpecs['pulldown']!);
      final s = run(c, [arms(170), arms(40, rightDeg: 90), arms(170)]);
      expect((s.good, s.partial), (0, 1));
      expect(s.faults, contains(J.lElbow));
    });
    test('Savurma hızındaki tekrar yanlış sayılır', () {
      final s =
          run(RepCounter(trackSpecs['pulldown']!), [arms(170), arms(50), arms(170)], ms: 20);
      expect((s.good, s.partial), (0, 1));
      expect(s.cue, contains('hızlı'));
    });
    test('Yandan bakışta tek taraf yeter', () {
      final s = run(RepCounter(trackSpecs['pushdown']!),
          [arms(80, onlyLeft: true), arms(172, onlyLeft: true), arms(80, onlyLeft: true)]);
      expect(s.bodyVisible, isTrue);
      expect(s.good, 1);
    });
  });

  testWidgets('Yemek ile spor bağlı: tarif yenince kalori ve protein güne işlenir', (t) async {
    final s = AppStore();
    await s.continueAsGuest();
    await s.saveBody(_body);
    late tk.Book book;
    late SharedPreferences prefs;
    await t.runAsync(() async {
      book = await tk.Book.load();
      prefs = await SharedPreferences.getInstance();
    });
    final kitchen = tks.AppStore(prefs, spor: SporYemekKoprusu(s));
    expect(kitchen.name, 'Deneme');
    final r = book.get('humus');
    await t.pumpWidget(MaterialApp(home: tkui.Detail(book, kitchen, r, null)));
    final button = find.textContaining('Yedim, güne ekle');
    await t.ensureVisible(button);
    await t.pumpAndSettle();
    await t.tap(button);
    await t.pump(const Duration(seconds: 3));
    expect(s.todayMeals.single.name, r.name);
    expect(s.kcalToday, greaterThan(0));
    expect(s.proteinToday, greaterThan(0));
    // Beğenilen tarif, fotoğrafı ve atıfıyla paylaşım ekranına gider.
    expect(find.text('Beğendim, medyada paylaş', skipOffstage: false), findsOneWidget);
    // Yağ yakma hedefinde önerilen tarifler kalan kaloriye sığar.
    for (final x in tkui.goalRecipes(book, kitchen)) {
      expect(x.basis(book, 0, kitchen.edit(x), true)!, lessThan(s.targets!.calories));
    }
    await t.pumpWidget(const SizedBox());
    kitchen.dispose();
  });

  test('Medya ve Liste: paylaşım, fotoğraf ve onay hesaba özel kalır, silinen fotoğraf gider',
      () async {
    var s = await open();
    await s.register('ali', 'gizli123');
    await s.saveBody(_body);
    await s.setListCountry('TR');
    await s.addPost(text: ' Merhaba ', photos: [Uint8List.fromList([1, 2, 3]), Uint8List.fromList([4])], stats: [('Kilo', '80 kg')]);
    await s.signOut();
    expect(s.posts, isEmpty);
    expect(s.listCountry, isNull);

    s = await open();
    await s.signIn('ali', 'gizli123');
    expect(s.listCountry, 'TR');
    final p = s.posts.single;
    expect(p.text, 'Merhaba');
    expect(p.stats.single, ('Kilo', '80 kg'));
    expect(await s.postBytes(p), [
      [1, 2, 3],
      [4]
    ]);
    await s.updatePost(p.copyWith(text: 'Yeni', stats: const []));
    final edited = s.posts.single;
    expect((edited.text, edited.at), ('Yeni', p.at));
    expect(edited.stats, isEmpty);
    final files = s.postFiles(edited);
    expect(files.every((f) => f.existsSync()), isTrue);
    await s.removePost(edited);
    expect(files.any((f) => f.existsSync()), isFalse);
    await s.setListCountry(null);
    s = await open();
    expect(s.posts, isEmpty);
    expect(s.listCountry, isNull);
  });

  test('Paylaşım: eski kayıttaki tek fotoğraf okunur, karşılaştırma ve gün kilosu', () async {
    final old = Post.fromJson({'t': 5, 'x': 'a', 'f': 'medya_1.jpg', 's': <dynamic>[]});
    expect(old.files, ['medya_1.jpg']);
    expect(old.isComparison, isFalse);
    final c = Post.fromJson(Post(at: DateTime(2026), files: ['a', 'b'], dates: ['x', 'y']).toJson());
    expect(c.isComparison, isTrue);

    final s = await open();
    await s.continueAsGuest();
    s.weights.addAll([
      WeightEntry(90, DateTime(2026, 1, 10, 9)),
      WeightEntry(85, DateTime(2026, 2, 10, 20)),
    ]);
    expect(s.weightOn(DateTime(2026, 1, 1)), 90);
    expect(s.weightOn(DateTime(2026, 2, 9)), 90);
    expect(s.weightOn(DateTime(2026, 2, 10, 8)), 85);
  });

  test('Su serisi: hedefin tutulduğu günler, bugün tamamlanmadıysa dünden sayılır', () async {
    final s = await open();
    await s.continueAsGuest();
    await s.saveBody(_body);
    final n = DateTime.now();
    String key(int back) => AppStore.dayKey(DateTime(n.year, n.month, n.day - back));
    s.water.addAll({key(1): s.waterGoal, key(2): s.waterGoal, key(3): s.waterGoal - 1, key(4): 20});
    expect(s.waterStreak, 2);
    await s.addWater(s.waterGoal);
    expect(s.waterStreak, 3);
  });

  testWidgets('Baştan sona: tanıtım, hesap, form, hareket seçimi', (t) async {
    t.view.physicalSize = const Size(412 * 2, 892 * 2);
    t.view.devicePixelRatio = 2;
    addTearDown(t.view.reset);
    // Akıştaki günün hareketi durmadan oynar, pumpAndSettle bitmezdi.
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    // Dosya yazımı test saatinde beklemesin.
    messenger.setMockMethodCallHandler(
        const MethodChannel('mentality_fit/storage'), (_) async => null);
    final s = AppStore();
    await t.pumpWidget(MentalityFitApp(store: s));
    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();

    expect(find.text('Hesap oluştur'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(0), 'deneme');
    await t.enterText(find.byType(TextField).at(1), 'sifre123');
    await t.enterText(find.byType(TextField).at(2), 'sifre12');
    await t.tap(find.text('Hesabı oluştur'));
    await t.pumpAndSettle();
    expect(find.text('Şifreler aynı değil.'), findsOneWidget);
    await t.enterText(find.byType(TextField).at(2), 'sifre123');
    await t.tap(find.text('Hesabı oluştur'));
    await t.pumpAndSettle();

    final fields = find.byType(TextFormField);
    for (final (i, v) in ['Deneme', '180', '80', '30'].indexed) {
      await t.enterText(fields.at(i), v);
    }
    await t.scrollUntilVisible(find.text('Kaydet ve devam et'), 300,
        scrollable: find.byType(Scrollable).first);
    await t.tap(find.text('Kaydet ve devam et'));
    await t.pumpAndSettle();
    t.takeException(); // test yazı tipi üst karta geniş geliyor
    expect(s.body!.heightCm, 180);

    // İlk açılan bölümün öğreticisi; ikinci girişte çıkmaz.
    expect(find.text('Günün özeti'), findsOneWidget);
    await t.tap(find.text('İleri'));
    await t.pumpAndSettle();
    await t.tap(find.text('İleri'));
    await t.pumpAndSettle();
    await t.tap(find.text('Anladım'));
    await t.pumpAndSettle();
    // Antrenman bildirimi bir kez sorulur.
    expect(s.workoutReminderAsked, isFalse);
    await t.tap(find.text('Şimdi değil'));
    await t.pumpAndSettle();
    expect((s.workoutReminderAsked, s.workoutReminder), (true, null));

    // Medya ve Liste: sıralama onaysız açılmaz, artı fotoğraf mı yazı mı diye sorar.
    await t.tap(find.text('Medya ve Liste'));
    await t.pumpAndSettle();
    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();
    expect(s.seenGuides, {'Antrenman', 'Medya ve Liste'});
    await t.tap(find.byTooltip('Sıralama'));
    await t.pumpAndSettle();
    expect(find.text('Listede görünmek istediğinden emin misin?'), findsOneWidget);
    await t.tap(find.text('Vazgeç'));
    await t.pumpAndSettle();
    expect(s.listCountry, isNull);
    expect(find.text('Listede değilsin'), findsOneWidget);
    await t.tap(find.text('Bilgileri gör ve katıl'));
    await t.pumpAndSettle();
    await t.tap(find.text('Seç'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'turkiye');
    await t.pumpAndSettle();
    await t.tap(find.text('Türkiye'));
    await t.pumpAndSettle();
    await t.tap(find.text('Evet, listede görün'));
    await t.pumpAndSettle();
    expect(s.listCountry, 'TR');
    expect(find.textContaining('180 cm, 80 kg'), findsWidgets);

    await t.tap(find.byTooltip('Ekle'));
    await t.pumpAndSettle();
    expect(find.text('Fotoğraf'), findsOneWidget);
    await t.tap(find.text('Yazı'));
    await t.pumpAndSettle();
    await t.enterText(find.byType(TextField).last, 'İlk gün tamam');
    await t.pumpAndSettle();
    // Her paylaşımda onay istenir; vazgeçince eklenmez.
    await t.tap(find.text('Paylaş'));
    await t.pumpAndSettle();
    expect(find.textContaining('Kartta yazı ve antrenman serisi var.'), findsOneWidget);
    await t.tap(find.text('Vazgeç'));
    await t.pumpAndSettle();
    expect(s.posts, isEmpty);
    await t.tap(find.text('Paylaş'));
    await t.pumpAndSettle();
    await t.tap(find.text('Evet, paylaş'));
    await t.pumpAndSettle();
    expect(find.text('İlk gün tamam'), findsOneWidget);
    // Boy ve kilo elle seçilmedikçe karta girmez.
    expect(s.posts.single.stats.map((e) => e.$1), ['Antrenman serisi']);
    // Beğeni ve paylaşım sayfası.
    await t.tap(find.bySemanticsLabel('Beğen').first);
    await t.pumpAndSettle();
    expect(s.posts.single.liked, isTrue);
    await t.tap(find.text('İlk gün tamam'));
    await t.pumpAndSettle();
    expect(find.text('Yanıtını yaz'), findsOneWidget);
    await t.pageBack();
    await t.pumpAndSettle();

    // Kamera bölümü açık.
    await t.tap(find.text('Kamera'));
    await t.pumpAndSettle();
    await t.tap(find.text('Geç'));
    await t.pumpAndSettle();
    expect(find.text('Tabağını tara'), findsOneWidget);
    await t.tap(find.text('Medya ve Liste'));
    await t.pumpAndSettle();
    // Akıştaki sekmenin adı da Antrenman; alttaki menüye dokunulur.
    await t.tap(find.text('Antrenman').last);
    await t.pumpAndSettle();

    // Hareket: "Birlikte mi, tek başına mı?"
    final list = find.byType(CustomScrollView).first;
    for (var i = 0; i < 12 && find.byType(ExerciseAnimation).evaluate().isEmpty; i++) {
      await t.drag(list, const Offset(0, -250));
      await t.pump();
    }
    await t.drag(list, const Offset(0, -250));
    await t.pumpAndSettle();
    await t.tap(find.byType(ExerciseAnimation).first);
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    expect(find.text('Birlikte mi, tek başına mı?'), findsOneWidget);
    await t.tap(find.text('Tek başına'));
    await t.pump();
    await t.pump(const Duration(seconds: 1));
    await t.pump(const Duration(seconds: 1));
    expect(find.byType(ExerciseScreen), findsOneWidget);
    expect(find.text('Yapay zeka koçu kapalı, gelecekte'), findsOneWidget);
  });
}

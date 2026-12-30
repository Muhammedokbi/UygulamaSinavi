import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'baglanti.dart';
import 'models.dart';
import 'clocks.dart';

const badgeKeys = [
  'first-recipe',
  'three-recipes',
  'first-favorite',
  'first-task',
  'five-hearts',
  'ten-foods',
  'first-note',
  'two-tasks',
  'ten-recipes',
  'cookbook',
  'three-days',
  'five-notes',
  'twenty-recipes',
  'ten-hearts',
  'seven-days',
  'master',
];
const badgeGoals = [1, 3, 1, 1, 5, 10, 1, 2, 10, 1, 3, 5, 20, 10, 7, 48];
const ovenNames = ['Çelik', 'Ladin', 'Vişne', 'Gece', 'Bakır'];
const ovenGoals = [0, 1, 3, 6, 10];

class AppStore extends ChangeNotifier {
  final String profileId;
  static const primary = 'home';
  String get dataKey =>
      profileId == primary ? 'tarifkutusu.v1' : 'tarifkutusu.user.$profileId';
  String get introKey => profileId == primary
      ? 'tarifkutusu.welcome'
      : 'tarifkutusu.welcome.$profileId';
  int avatar = 0, oven = 0;
  int personalizationRevision = 0;
  String titleKey = '';
  int get ovenChoice =>
      oven >= 0 && oven < ovenNames.length && badges.length >= ovenGoals[oven]
      ? oven
      : 0;
  int progress(int i) => switch (i) {
    0 || 1 || 8 || 12 || 15 => tried.length,
    2 || 4 || 13 => favorites.length,
    3 || 7 => tasks.length,
    5 => pantry.length,
    6 || 11 => notes.values.where((v) => v.trim().isNotEmpty).length,
    9 => albums.values.where((e) => e.isNotEmpty).length,
    10 || 14 => journal.values.where((e) => e.isNotEmpty).length,
    _ => 0,
  };

  final SharedPreferences prefs;
  late final clocks = KitchenClocks(prefs);
  @override
  void dispose() {
    clocks.dispose();
    super.dispose();
  }

  Set<String> favorites = {}, tried = {}, tasks = {}, badges = {}, pantry = {};
  Map<String, dynamic> sessions = {};
  Map<String, RecipeEdit> edits = {};
  String name = 'Aşçı', seal = 'Apron';
  bool vegetarian = false, quick = false, largeText = false;
  String? saveError;
  bool shake = true;
  late bool introduced;
  Set<String> tastes = {};
  Future<void> completeIntro() async {
    introduced = true;
    notifyListeners();
    try {
      if (!await prefs.setBool(introKey, true)) {
        throw StateError('write');
      }
    } catch (_) {
      saveError = 'Karşılama tercihi kaydedilemedi.';
      notifyListeners();
    }
  }

  Map<String, String> notes = {}, expiry = {};
  Map<String, Set<String>> albums = {}, journal = {};
  Set<String> shopping = {}, bought = {};
  static String day(DateTime time) => time.toIso8601String().split('T').first;
  int? days(String food, {DateTime? now}) {
    final today = now ?? DateTime.now();
    final until = DateTime.tryParse(expiry[food] ?? '');
    if (until == null) return null;
    return DateTime.utc(
      until.year,
      until.month,
      until.day,
    ).difference(DateTime.utc(today.year, today.month, today.day)).inDays;
  }

  Set<String> get available => pantry.where((f) => (days(f) ?? 1) >= 0).toSet();
  Set<String> get urgent => available.where((f) => (days(f) ?? 4) <= 3).toSet();
  List<Recipe> rescue(Book b) {
    final due = urgent, have = available;
    int count(Recipe r) =>
        r.ingredients.where((i) => due.contains(i.food)).length;
    return b.recipes.where((r) => recommends(r) && count(r) > 0).toList()
      ..sort((a, z) {
        final diff = count(z) - count(a);
        return diff != 0
            ? diff
            : a.missing(have).length.compareTo(z.missing(have).length);
      });
  }

  void addMissing(Recipe r) {
    for (final i in r.ingredients) {
      if (i.food != 'Water' &&
          !available.contains(i.food) &&
          edit(r).amount(i) > 0) {
        shopping.add(i.food);
        bought.remove(i.food);
      }
    }
    save();
  }

  /// Spor tarafıyla bağlantı; yoksa null.
  final SporBaglantisi? spor;

  AppStore(this.prefs, {this.profileId = primary, this.spor}) {
    name = spor?.name?.split(' ').first ?? name;
    introduced = prefs.getBool(introKey) ?? false;
    try {
      final raw = prefs.getString(dataKey);
      if (raw != null) {
        final j = jsonDecode(raw) as Map<String, dynamic>;
        Set<String> set(String k) =>
            (j[k] as List? ?? []).whereType<String>().toSet();
        Map<String, Set<String>> lists(String k) => {
          for (final entry in ((j[k] as Map?) ?? {}).entries)
            entry.key: (entry.value as List).whereType<String>().toSet(),
        };
        tastes = set('tastes');
        albums = lists('albums');
        journal = lists('journal');
        notes = Map<String, String>.from(j['notes'] ?? {});
        expiry = Map<String, String>.from(j['expiry'] ?? {});
        shopping = set('shopping');
        bought = set('bought');
        shake = j['shake'] ?? true;
        favorites = set('favorites');
        tried = set('tried');
        tasks = set('tasks');
        badges = set('badges');
        pantry = set('pantry');
        avatar = (j['avatar'] as int? ?? 0).clamp(0, 5);
        oven = j['oven'] as int? ?? 0;
        titleKey = j['titleKey'] ?? '';
        name = j['name'] ?? name;
        seal = j['seal'] ?? 'Apron';
        vegetarian = j['vegetarian'] ?? false;
        quick = j['quick'] ?? false;
        largeText = j['largeText'] ?? false;
        sessions = Map<String, dynamic>.from(j['sessions'] ?? {});
        edits = (j['edits'] as Map<String, dynamic>? ?? {}).map(
          (k, v) => MapEntry(k, RecipeEdit.fromJson(v)),
        );
        award();
      }
    } catch (_) {
      saveError =
          'Kayıtlı veriler okunamadı. Yeni değişiklikler kaydedilebilir.';
    }
  }
  RecipeEdit edit(Recipe r) =>
      edits[r.id] ??
      (sessions[r.id] != null
          ? RecipeEdit.fromJson(sessions[r.id])
          : RecipeEdit(r.servings));
  Future<void> _pending = Future.value();
  void save() {
    award();
    final data = jsonEncode({
      'avatar': avatar,
      'oven': oven,
      'titleKey': titleKey,
      'notes': notes,
      'expiry': expiry,
      'tastes': tastes.toList(),
      'shake': shake,
      'shopping': shopping.toList(),
      'bought': bought.toList(),
      'albums': albums.map((k, v) => MapEntry(k, v.toList())),
      'journal': journal.map((k, v) => MapEntry(k, v.toList())),
      'favorites': favorites.toList(),
      'tried': tried.toList(),
      'tasks': tasks.toList(),
      'badges': badges.toList(),
      'pantry': pantry.toList(),
      'name': name,
      'seal': seal,
      'vegetarian': vegetarian,
      'quick': quick,
      'largeText': largeText,
      'sessions': sessions,
      'edits': edits.map((k, v) => MapEntry(k, v.toJson())),
    });
    _pending = _pending.then((_) async {
      try {
        if (!await prefs.setString(dataKey, data)) {
          throw StateError('write');
        }
      } catch (_) {
        saveError = 'Değişiklikler kaydedilemedi.';
        notifyListeners();
      }
    });
    notifyListeners();
  }

  Future<void> flush() => _pending;
  void award() {
    for (int i = 0; i < badgeKeys.length; i++) {
      if (progress(i) >= badgeGoals[i]) badges.add(badgeKeys[i]);
    }
  }

  void favorite(Recipe r) {
    favorites.contains(r.id) ? favorites.remove(r.id) : favorites.add(r.id);
    save();
  }

  void selectFood(String f) {
    if (!pantry.add(f)) {
      pantry.remove(f);
      expiry.remove(f);
    }
    if (pantry.length >= 3) tasks.add('pantry-basics');
    save();
  }

  /// Yeni alınan ya da kamerada görülen malzemeleri dolaba koyar, alışveriş
  /// listesinden düşer. Tazesi geldiği için eski son kullanma tarihi silinir.
  void stock(Set<String> foods) {
    pantry.addAll(foods);
    foods.forEach(expiry.remove);
    shopping.removeAll(foods);
    bought.removeAll(foods);
    if (pantry.length >= 3) tasks.add('pantry-basics');
    save();
  }

  void markTried(Recipe r) {
    (journal[day(DateTime.now())] ??= <String>{}).add(r.id);
    tried.add(r.id);
    if (r.missing(available).isEmpty) tasks.add('cook-from-pantry');
    save();
  }

  bool recommends(Recipe r) =>
      (!vegetarian || r.vegetarian) && (!quick || r.minutes < 30);
  void setEdit(Recipe r, RecipeEdit e) {
    edits[r.id] = e;
    if (sessions.containsKey(r.id)) {
      sessions[r.id] = {...e.toJson(), 'step': sessions[r.id]['step']};
    }
    save();
  }

  void step(Recipe r, int step) {
    sessions[r.id] = {
      ...edit(r).toJson(),
      'step': step.clamp(0, r.steps.length - 1),
    };
    save();
  }

  void finish(Recipe r) {
    sessions.remove(r.id);
    markTried(r);
  }
}

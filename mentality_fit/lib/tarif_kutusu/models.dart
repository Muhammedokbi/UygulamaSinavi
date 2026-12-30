import 'dart:convert';

import 'package:flutter/services.dart';

String fold(String value) {
  var text = value.toLowerCase();
  const letters = {
    'ı': 'i',
    'İ': 'i',
    'ş': 's',
    'ğ': 'g',
    'ü': 'u',
    'ö': 'o',
    'ç': 'c',
    'â': 'a',
    'î': 'i',
    'û': 'u',
  };
  letters.forEach((a, b) => text = text.replaceAll(a, b));
  return text.replaceAll(RegExp('[\u0300-\u036f]'), '');
}

class Ingredient {
  final String food;
  final int grams;
  final bool required;
  Ingredient(Map<String, dynamic> j)
    : food = j['food'],
      grams = j['grams'],
      required = j['pantryRequired'];
}

class DishPhoto {
  final String asset, caption, kind;
  final Map<String, String> credit;
  const DishPhoto(this.asset, this.caption, this.kind, this.credit);
  factory DishPhoto.fromJson(Map<String, dynamic> data) => DishPhoto(
    data['photo'],
    data['caption'],
    data['photoKind'],
    Map<String, String>.from(data['photoCredit']),
  );
}

class StepData {
  final List<DishPhoto> photos;
  List<String> get moves => instruction.split(RegExp(r'(?<=[.!?])\s+'));
  final String title, instruction, cue, photo, caption, kind;
  final Map<String, String> credit;
  final int? minutes;
  StepData(Map<String, dynamic> j)
    : photos = [
        DishPhoto.fromJson(j),
        for (final m in j['more'] ?? []) DishPhoto.fromJson(m),
      ],
      title = j['title'],
      instruction = j['instruction'],
      cue = j['visualCue'],
      photo = j['photo'],
      caption = j['caption'],
      kind = j['photoKind'],
      credit = Map<String, String>.from(j['photoCredit']),
      minutes = j['timerMinutes'];
}

class RecipeEdit {
  final int servings;
  final Map<String, int> grams;
  RecipeEdit(this.servings, [Map<String, int>? grams]) : grams = grams ?? {};
  int amount(Ingredient i) => grams[i.food] ?? i.grams;
  Map<String, dynamic> toJson() => {'servings': servings, 'grams': grams};
  factory RecipeEdit.fromJson(Map<String, dynamic> j) => RecipeEdit(
    (j['servings'] as int? ?? 1).clamp(1, 24),
    (j['grams'] as Map<String, dynamic>? ?? {}).map(
      (k, v) => MapEntry(k, (v as num).toInt().clamp(0, 5000)),
    ),
  );
}

class Recipe {
  final String tip;
  final Map<String, String> video;
  late final gallery = <({int step, DishPhoto pic})>[
    (step: 0, pic: DishPhoto('food_$id', name, 'Sunum', credit)),
    for (final (i, s) in steps.indexed)
      for (final p in s.photos) (step: i + 1, pic: p),
  ];
  int position(String asset) => gallery.indexWhere((f) => f.pic.asset == asset);
  final String id, name, description, category;
  final Map<String, String> credit;
  final Map<String, dynamic>? origin;
  final int minutes, servings;
  final int? cookedGrams;
  final bool baked, vegetarian;
  final List<Ingredient> ingredients;
  final List<StepData> steps;
  Recipe(Map<String, dynamic> j)
    : tip = j['tip'],
      video = Map<String, String>.from(j['video']),
      id = j['id'],
      credit = Map<String, String>.from(j['credit']),
      origin = j['origin'],
      category = j['category'] ?? 'Ana yemek',
      name = j['name'],
      description = j['description'],
      minutes = j['minutes'],
      servings = j['servings'],
      cookedGrams = j['cookedGrams'],
      baked = j['baked'],
      vegetarian = j['vegetarian'],
      ingredients = (j['ingredients'] as List)
          .map((i) => Ingredient(i))
          .toList(),
      steps = (j['steps'] as List).map((i) => StepData(i)).toList();
  List<String> missing(Set<String> pantry) => ingredients
      .where((i) => i.required && !pantry.contains(i.food))
      .map((i) => i.food)
      .toList();
  RecipeEdit scaled(int servings) {
    final n = servings.clamp(1, 24);
    return RecipeEdit(n, {
      for (final i in ingredients)
        i.food: (i.grams * n / this.servings).round().clamp(0, 5000),
    });
  }

  double? weight(RecipeEdit edit) => cookedGrams == null
      ? null
      : cookedGrams! *
            ingredients.fold<int>(0, (s, i) => s + edit.amount(i)) /
            ingredients.fold<int>(0, (s, i) => s + i.grams);
  double? total(Book book, int nutrient, RecipeEdit edit) {
    var result = 0.0;
    for (final i in ingredients) {
      final g = edit.amount(i);
      if (g == 0) continue;
      final values = book.foods[i.food]['nutrition'] as List?;
      if (values == null) return null;
      result += (values[nutrient] as num) * g / 100;
    }
    return result;
  }

  double? basis(Book book, int nutrient, RecipeEdit edit, bool portion) {
    final t = total(book, nutrient, edit);
    if (t == null) return null;
    if (portion) return t / edit.servings;
    final w = weight(edit);
    return w == null || w <= 0 ? null : t * 100 / w;
  }
}

class Book {
  final Map<String, dynamic> foods;
  final List<Recipe> recipes;
  Book(Map<String, dynamic> j)
    : foods = j['foods'],
      recipes = (j['recipes'] as List).map((r) => Recipe(r)).toList();
  static Future<Book> load() async =>
      Book(jsonDecode(await rootBundle.loadString('assets/tarif_kutusu/data/recipes.json')));
  String label(String food) => foods[food]['label'];
  Recipe get(String id) =>
      recipes.firstWhere((r) => r.id == id, orElse: () => recipes.first);
  List<String> get pantryFoods => recipes
      .expand((r) => r.ingredients)
      .where((i) => i.required)
      .map((i) => i.food)
      .toSet()
      .toList();
  List<Recipe> search(String q, Set<String> filters) {
    final words = fold(q).split(RegExp(r'\s+')).where((s) => s.isNotEmpty);
    return recipes.where((r) {
      final text = fold(
        '${r.name} ${r.category} ${r.ingredients.map((i) => label(i.food)).join(' ')}',
      );
      return words.every(text.contains) &&
          (!filters.contains('Fırında') || r.baked) &&
          (!filters.contains('Vejetaryen') || r.vegetarian) &&
          (!filters.contains('30 dk altı') || r.minutes < 30);
    }).toList();
  }

  List<Recipe> matches(Set<String> pantry) {
    if (pantry.isEmpty) return [];
    final list = recipes
        .where(
          (r) =>
              r.missing(pantry).length <
              r.ingredients.where((i) => i.required).length,
        )
        .toList();
    list.sort((a, b) {
      final d = a.missing(pantry).length - b.missing(pantry).length;
      return d == 0 ? recipes.indexOf(a) - recipes.indexOf(b) : d;
    });
    return list;
  }
}

const nutrientLabels = ['Kalori', 'Protein', 'Karbonhidrat', 'Yağ'];
String metric(double? value, int nutrient) => value == null
    ? 'Veri yok'
    : nutrient == 0
    ? '${value.round()} kcal'
    : '${value.toStringAsFixed(1).replaceAll('.', ',')} g';

part of 'tarif_kutusu.dart';

/// Bir porsiyonun kalorisi ve proteini; malzeme verisi eksikse null.
({int kcal, int protein})? _portion(Book b, AppStore s, Recipe r) {
  final k = r.basis(b, 0, s.edit(r), true), p = r.basis(b, 1, s.edit(r), true);
  return k == null || p == null ? null : (kcal: k.round(), protein: p.round());
}

/// Bir porsiyonu spor günlüğüne yazar. Yazılamıyorsa false döner.
bool logPortion(Book b, AppStore s, Recipe r) {
  final spor = s.spor, v = _portion(b, s, r);
  if (spor == null || v == null) return false;
  spor.ate(r.name, v.kcal, v.protein);
  return true;
}

/// Tarif sayfasında "Yedim, güne ekle".
Widget ateButton(BuildContext c, Book b, AppStore s, Recipe r) {
  final v = _portion(b, s, r);
  if (s.spor == null || v == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 14),
    child: action(
      c,
      'Yedim, güne ekle · ${v.kcal} kcal',
      () => feedback(
        c,
        s,
        () => logPortion(b, s, r),
        message: '1 porsiyon güne eklendi: ${v.kcal} kcal, ${v.protein} g protein',
      ),
      icon: CupertinoIcons.plus,
      soft: true,
    ),
  );
}

/// Tarif sayfasında "Beğendim, medyada paylaş".
Widget shareButton(BuildContext c, Book b, AppStore s, Recipe r) {
  final spor = s.spor, v = _portion(b, s, r);
  if (spor == null) return const SizedBox.shrink();
  return Padding(
    padding: const EdgeInsets.only(top: 14),
    child: action(
      c,
      'Beğendim, medyada paylaş',
      () => spor.share(
        c,
        name: r.name,
        facts: [
          if (v != null) ('Kalori', '${v.kcal} kcal'),
          if (v != null) ('Protein', '${v.protein} g'),
          ('Hazırlama', '${r.minutes} dk'),
        ],
        photo: 'assets/tarif_kutusu/images/food_${r.id}.webp',
        credit:
            'Fotoğraf: ${r.credit['artist']}, Wikimedia Commons, ${r.credit['license']}',
      ),
      icon: CupertinoIcons.share,
      soft: true,
    ),
  );
}

/// Spor hedefine uyan tarifler.
List<Recipe> goalRecipes(Book b, AppStore s) {
  final spor = s.spor!;
  final left = spor.kcalGoal - spor.kcalToday;
  final list = [
    for (final r in b.recipes)
      if (s.recommends(r))
        if (_portion(b, s, r) case final v? when v.kcal > 0) (r: r, v: v),
  ];
  double score(({int kcal, int protein}) v) {
    // Yağ yakarken kalori başına protein, kas kazanırken toplam protein,
    // aksi halde öğün başına hedefin üçte birine yakınlık.
    final base = spor.wantsFatLoss
        ? v.protein / v.kcal * 1000
        : spor.wantsGain
        ? v.protein.toDouble()
        : -(v.kcal - spor.kcalGoal / 3).abs();
    return v.kcal > left ? base - 10000 : base;
  }

  list.sort((x, y) => score(y.v).compareTo(score(x.v)));
  return [for (final e in list.take(3)) e.r];
}

/// Keşfet'te günlük kalori, protein ve hedefe uygun tarifler.
Widget dayCard(Book b, AppStore s, void Function(Recipe) details) {
  final spor = s.spor;
  if (spor == null) return const SizedBox.shrink();
  return ListenableBuilder(
    listenable: spor,
    builder: (c, _) {
      if (spor.kcalGoal == 0) return const SizedBox.shrink();
      Widget row(String label, int now, int goal, String unit) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Expanded(child: Text(label, style: body(15, ink, FontWeight.w700))),
              Text('$now / $goal $unit', style: body(14, muted)),
            ],
          ),
          gap(8),
          bar(c, (now / goal).clamp(0.0, 1.0)),
        ],
      );
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          heading('Spor hedefin'),
          panel(
            Column(
              children: [
                row('Kalori', spor.kcalToday, spor.kcalGoal, 'kcal'),
                gap(16),
                row('Protein', spor.proteinToday, spor.proteinGoal, 'g'),
              ],
            ),
          ),
          gap(14),
          Text(
            spor.wantsFatLoss
                ? 'Yağ yakma hedefine uygun, proteini yüksek tarifler'
                : spor.wantsGain
                ? 'Kas kazanma hedefine uygun, bol proteinli tarifler'
                : 'Günlük hedefine uygun tarifler',
            style: body(15, muted),
          ),
          gap(10),
          for (final r in goalRecipes(b, s)) ...[
            rowRecipe(
              r,
              () => details(r),
              '${_portion(b, s, r)!.kcal} kcal · ${_portion(b, s, r)!.protein} g protein',
            ),
            gap(10),
          ],
        ],
      );
    },
  );
}

/// Koçun kullandığı özet: favori tarifler ve hedefe uygun olanlar, bir
/// porsiyonun gerçek değerleriyle.
({
  List<String> favoriler,
  List<String> oneriler,
  List<String> dolap,
  List<String> dolapla,
})
yemekOzeti(
  Book b,
  SharedPreferences prefs,
  String owner,
  SporBaglantisi spor,
) {
  final s = AppStore(
    prefs,
    profileId: owner.isEmpty ? AppStore.primary : owner,
    spor: spor,
  );
  String line(Recipe r) {
    final v = _portion(b, s, r);
    return v == null
        ? r.name
        : '${r.name} (${v.kcal} kcal, ${v.protein} g protein)';
  }

  final result = (
    favoriler: [
      for (final r in b.recipes)
        if (s.favorites.contains(r.id)) line(r),
    ].take(5).toList(),
    oneriler: spor.kcalGoal == 0
        ? <String>[]
        : [for (final r in goalRecipes(b, s)) line(r)],
    dolap: [
      for (final f in s.available)
        if (b.foods.containsKey(f)) b.label(f),
    ],
    dolapla: [
      for (final r in b.matches(s.available))
        if (s.recommends(r) && r.missing(s.available).isEmpty) line(r),
    ].take(5).toList(),
  );
  s.dispose();
  return result;
}

part of 'tarif_kutusu.dart';

const filtersList = ['Fırında', 'Vejetaryen', '30 dk altı'];

class Home extends StatefulWidget {
  final Book b;
  final AppStore s;
  const Home({super.key, required this.b, required this.s});
  @override
  State<Home> createState() => _HomeState();
}

class _HomeState extends State<Home> {
  Book get b => widget.b;
  AppStore get s => widget.s;
  int index = 0, featured = 0, previous = 0;
  final search = TextEditingController();
  final focus = FocusNode();
  final filters = <String>{};
  bool liked = false;
  bool gridMode = false, bookMode = false;
  String category = 'Tümü';
  int hour = DateTime.now().hour;
  late List<Recipe> menu = menuFor(b, s, hour);
  final platterKey = GlobalKey<_PlatterState>();
  Timer? dayTimer;
  @override
  void initState() {
    super.initState();
    preferenceKey = preferences;
    s.addListener(updatePreferences);
    DeviceInput.install();
    DeviceInput.shake = handleShake;
    dayTimer = Timer.periodic(const Duration(minutes: 1), (_) {
      final now = DateTime.now().hour;
      if (now != hour) {
        setState(() {
          hour = now;
          menu = menuFor(b, s, hour);
          featured = 0;
          platterKey.currentState?.snap(0);
        });
      }
    });
  }

  late String preferenceKey = preferences;
  String get preferences =>
      '${s.quick}/${s.vegetarian}/${s.tastes.join(",")}/${s.personalizationRevision}';
  void updatePreferences() {
    if (!mounted || preferenceKey == preferences) return;
    preferenceKey = preferences;
    setState(() {
      menu = menuFor(b, s, hour);
      featured = 0;
    });
    platterKey.currentState?.snap(0);
  }

  void handleShake() {
    if (mounted &&
        index == 0 &&
        s.shake &&
        ModalRoute.of(context)?.isCurrent == true) {
      surprise();
    }
  }

  void surprise() {
    final p = platterKey.currentState;
    if (p == null) return;
    final candidates = menu
        .where((r) => s.recommends(r) && r != menu[p.current])
        .toList();
    if (candidates.isEmpty) return;
    final r = candidates[math.Random().nextInt(candidates.length)];
    final distance = (menu.indexOf(r) - p.current) % menu.length;
    p.snap(
      p.pos.value.round() +
          (distance > menu.length / 2 ? distance - menu.length : distance),
    );
  }

  void categories() {
    sheet(
      context,
      Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('İçindekiler', style: serif(32)),
          gap(10),
          for (final k in {'Tümü', ...b.recipes.map((r) => r.category)})
            Press(
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 13),
                child: Row(
                  children: [
                    Expanded(child: Text(k, style: body(17))),
                    if (category == k)
                      Icon(CupertinoIcons.check_mark, color: tone(context)),
                    gap(10),
                    Text(
                      '${b.recipes.where((r) => k == 'Tümü' || r.category == k).length}',
                      style: body(15, muted),
                    ),
                  ],
                ),
              ),
              () {
                setState(() => category = k);
                Navigator.pop(context);
              },
            ),
        ],
      ),
    );
  }

  late Recipe left = b.recipes.first, right = b.recipes[1];
  @override
  void dispose() {
    dayTimer?.cancel();
    if (DeviceInput.shake == handleShake) DeviceInput.shake = null;
    s.removeListener(updatePreferences);
    search.dispose();
    focus.dispose();
    super.dispose();
  }

  void go(int i) {
    focus.unfocus();
    if (index == i) return;
    HapticFeedback.selectionClick();
    setState(() {
      previous = index;
      index = i;
    });
  }

  void find() {
    go(1);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) focus.requestFocus();
    });
  }

  void details(Recipe r, [String? tag]) => open(context, Detail(b, s, r, tag));
  void filterSheet() {
    final draft = {...filters};
    var saved = liked;
    sheet(
      context,
      StatefulBuilder(
        builder: (c, refresh) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Tarifleri süz', style: serif(32)),
            gap(16),
            for (final f in [...filtersList, 'Favorilerim']) ...[
              Press(
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 15),
                  child: Row(
                    children: [
                      Expanded(child: Text(f, style: body(17))),
                      Icon(
                        (f == 'Favorilerim' ? saved : draft.contains(f))
                            ? CupertinoIcons.check_mark_circled_solid
                            : CupertinoIcons.circle,
                        color: tone(c),
                      ),
                    ],
                  ),
                ),
                () => refresh(() {
                  if (f == 'Favorilerim') {
                    saved = !saved;
                  } else if (!draft.add(f)) {
                    draft.remove(f);
                  }
                }),
              ),
              Divider(height: 1, color: line),
            ],
            gap(24),
            action(c, 'Tarifleri göster', () {
              setState(() {
                filters
                  ..clear()
                  ..addAll(draft);
                liked = saved;
              });
              go(1);
              Navigator.pop(c);
            }),
          ],
        ),
      ),
    );
  }

  Widget header() => Row(
    children: [
      if (s.avatar != 0) ...[brand(35), gap(8)],
      Expanded(
        child: Text('TarifKutusu', style: body(18, ink, FontWeight.w700)),
      ),
      Press(
        Row(
          children: [
            Text('Profilim', style: body(14, muted)),
            gap(9),
            Container(
              width: 48,
              height: 48,
              decoration: BoxDecoration(
                color: wash(MFColors.bright, .13),
                shape: BoxShape.circle,
              ),
              child: avatarArt(s.avatar, 40),
            ),
          ],
        ),
        () => open(context, Profile(b, s)),
      ),
    ],
  );
  Widget searchBar(bool active) => panel(
    Row(
      children: [
        Expanded(
          child: active
              ? TextField(
                  controller: search,
                  focusNode: focus,
                  onChanged: (_) => setState(() {}),
                  textInputAction: TextInputAction.search,
                  decoration: InputDecoration(
                    hintText: 'Tarif veya malzeme ara',
                    prefixIcon: const Icon(CupertinoIcons.search, size: 21),
                    suffixIcon: search.text.isEmpty
                        ? null
                        : IconButton(
                            tooltip: 'Aramayı temizle',
                            icon: const Icon(
                              CupertinoIcons.clear_circled_solid,
                            ),
                            onPressed: () => setState(search.clear),
                          ),
                  ),
                )
              : Press(
                  Container(
                    constraints: const BoxConstraints(minHeight: 55),
                    padding: const EdgeInsets.only(left: 17),
                    child: Row(
                      children: [
                        Icon(CupertinoIcons.search, color: muted, size: 21),
                        gap(10),
                        Expanded(
                          child: Text(
                            'Tarif veya malzeme ara',
                            style: body(15, muted, FontWeight.w400),
                          ),
                        ),
                      ],
                    ),
                  ),
                  find,
                ),
        ),
        Container(width: 1, height: 22, color: line),
        circle(
          CupertinoIcons.slider_horizontal_3,
          'Filtreler',
          filterSheet,
          fg: tone(context),
        ),
        gap(4),
      ],
    ),
    pad: 0,
    radius: 19,
  );

  Widget daily() =>
      Platter(menu, s, featured, (v) => featured = v, details, key: platterKey);
  Widget mini(Recipe r, String parent) {
    final tag = '$parent-${r.id}';
    return Press(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          AspectRatio(
            aspectRatio: 1.32,
            child: Stack(
              fit: StackFit.expand,
              children: [
                photo('food_${r.id}', tag: tag, radius: 21),
                if (s.favorites.contains(r.id))
                  Positioned(
                    top: 10,
                    right: 10,
                    child: CircleAvatar(
                      radius: 15,
                      backgroundColor: snow,
                      child: Icon(
                        CupertinoIcons.heart_fill,
                        size: 16,
                        color: accent,
                      ),
                    ),
                  ),
              ],
            ),
          ),
          gap(11),
          Text(r.name, style: body(16, ink, FontWeight.w700)),
          gap(5),
          meta(
            CupertinoIcons.clock,
            '${r.minutes} dk  ·  ${s.edit(r).servings} porsiyon',
          ),
        ],
      ),
      () => details(r, tag),
    );
  }

  List<Widget> grid(List<Recipe> list, String parent) => [
    for (int i = 0; i < list.length; i += 2) ...[
      Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Expanded(child: mini(list[i], parent)),
          gap(16),
          Expanded(
            child: i + 1 < list.length
                ? mini(list[i + 1], parent)
                : const SizedBox.shrink(),
          ),
        ],
      ),
      gap(23),
    ],
  ];
  Widget explore() {
    final sessions = b.recipes
        .where((r) => s.sessions.containsKey(r.id))
        .toList();
    return scroll(
      [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: header(),
        ),
        gap(21),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Text.rich(
            TextSpan(
              style: serif(38),
              children: [
                const TextSpan(text: 'Bugün ne '),
                TextSpan(
                  text: 'pişirsek?',
                  style: serif(38, italic: true, color: accent),
                ),
              ],
            ),
          ),
        ),
        gap(17),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: searchBar(false),
        ),
        gap(14),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  mealFor(hour),
                  style: serif(24, italic: true, color: tone(context)),
                ),
              ),
              circle(
                CupertinoIcons.shuffle,
                'Rastgele tarif',
                surprise,
                fg: tone(context),
              ),
            ],
          ),
        ),
        daily(),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 5),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (sessions.isNotEmpty) ...[
                heading('Kaldığın yerden'),
                for (final r in sessions) ...[resume(r), gap(12)],
              ],
              dayCard(b, s, details),
              heading(
                'Hızlı seçimler',
                end: TextButton(
                  onPressed: () => go(1),
                  child: const Text('Tümünü gör'),
                ),
              ),
              ...grid([
                b.get('pankek'),
                b.get('humus'),
                b.get('spagetti'),
                b.get('kase'),
              ], 'quick'),
              action(
                context,
                'Elindekilerle tarif bul',
                () => go(2),
                icon: CupertinoIcons.bag,
                soft: true,
              ),
              gap(14),
              action(
                context,
                'Tarifleri karşılaştır',
                () => go(3),
                icon: CupertinoIcons.chart_bar,
                soft: true,
              ),
            ],
          ),
        ),
      ],
      side: 16,
      id: 'explore',
      bottom: 128,
    );
  }

  Widget resume(Recipe r) {
    final i = (s.sessions[r.id]['step'] as int).clamp(0, r.steps.length - 1);
    return Press(
      panel(
        Row(
          children: [
            photo(r.steps[i].photo, width: 76, height: 76, radius: 16),
            gap(14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(r.name, style: body(16, ink, FontWeight.w700)),
                  gap(4),
                  Text(
                    'Adım ${i + 1} · ${r.steps[i].title}',
                    maxLines: 2,
                    overflow: TextOverflow.ellipsis,
                    style: body(13, muted),
                  ),
                  gap(10),
                  bar(context, (i + 1) / r.steps.length),
                ],
              ),
            ),
            gap(14),
            Icon(
              CupertinoIcons.play_circle_fill,
              size: 32,
              color: tone(context),
            ),
          ],
        ),
        pad: 13,
      ),
      () => open(context, Cooking(b, s, r)),
    );
  }

  Widget archive() {
    final list = b
        .search(search.text, filters)
        .where((r) => category == 'Tümü' || r.category == category)
        .where((r) => !liked || s.favorites.contains(r.id))
        .toList();
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(21, 20, 21, 10),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (MediaQuery.viewInsetsOf(context).bottom == 0) ...[
                Row(
                  children: [
                    Expanded(child: Text('Tarifler', style: serif(36))),
                    circle(
                      CupertinoIcons.book,
                      bookMode ? 'Kitabı kapat' : 'Kitabı aç',
                      () => setState(() {
                        bookMode = !bookMode;
                        gridMode = false;
                      }),
                      fg: bookMode ? tone(context) : ink,
                    ),
                    gap(8),
                    circle(
                      gridMode
                          ? CupertinoIcons.list_bullet
                          : CupertinoIcons.square_grid_2x2,
                      gridMode ? 'Fihrist' : 'Fotoğraf görünümü',
                      () => setState(() {
                        gridMode = !gridMode;
                        bookMode = false;
                      }),
                    ),
                  ],
                ),
                gap(18),
              ],
              searchBar(true),
            ],
          ),
        ),
        Expanded(
          child: scroll(
            [
              Wrap(
                spacing: 10,
                runSpacing: 10,
                children: [
                  choice(
                    context,
                    category == 'Tümü' ? 'Kategoriler' : category,
                    category != 'Tümü',
                    categories,
                    leading: Icon(
                      CupertinoIcons.list_bullet,
                      size: 16,
                      color: category == 'Tümü' ? ink : snow,
                    ),
                  ),
                  if (!bookMode)
                    for (final f in filtersList)
                      choice(
                        context,
                        f,
                        filters.contains(f),
                        () => setState(() {
                          if (!filters.add(f)) {
                            filters.remove(f);
                          }
                        }),
                      ),
                  choice(
                    context,
                    'Favorilerim',
                    liked,
                    () => setState(() => liked = !liked),
                  ),
                ],
              ),
              gap(bookMode ? 4 : 24),
              if (list.isEmpty) ...[
                Text('Eşleşen tarif yok', style: serif(26)),
                gap(15),
                action(
                  context,
                  'Aramayı ve filtreleri temizle',
                  () => setState(() {
                    search.clear();
                    category = 'Tümü';
                    filters.clear();
                    liked = false;
                  }),
                  soft: true,
                ),
              ] else if (bookMode)
                PageAlbum(
                  list,
                  s,
                  details,
                  key: ValueKey(list.map((r) => r.id).join(',')),
                )
              else if (gridMode)
                ...grid(list, 'archive')
              else
                IndexCards(list, s, details),
            ],
            id: 'archive',
            bottom: 125,
          ),
        ),
      ],
    );
  }

  Widget pantry() {
    final rescue = s.rescue(b);
    final tracked = s.available.where((f) => b.foods[f]['pantryOnly'] == true);
    final matches = b.matches(s.available).where(s.recommends).toList();
    final ready = matches.where((r) => r.missing(s.available).isEmpty).toList();
    final rest = matches.where((r) => !ready.contains(r)).toList();
    return scroll(
      [
        gap(6),
        Row(
          children: [
            Expanded(child: Text('Mutfağım', style: serif(37))),
            circle(
              CupertinoIcons.slider_horizontal_3,
              'Tercihlerim',
              () => open(context, Preferences(s)),
            ),
          ],
        ),
        gap(12),
        Text(
          'Malzemelere dokun veya basılı tutup tepsiye sürükle.',
          style: body(16, muted, FontWeight.w400),
        ),
        gap(23),
        Tray(b, s),
        gap(18),
        action(
          context,
          'Alışveriş listesi · ${s.shopping.length}',
          () => open(context, Shopping(b, s)),
          icon: CupertinoIcons.cart,
          soft: true,
        ),
        if (s.pantry.isNotEmpty) ...[
          gap(10),
          action(
            context,
            'Son kullanma tarihleri',
            () => datePanel(context, b, s),
            icon: CupertinoIcons.calendar,
            soft: true,
          ),
          for (final f in s.pantry.difference(s.available))
            Text('${b.label(f)} · Tarihi geçti', style: body(15, muted)),
          if (s.urgent.isNotEmpty) ...[
            heading('Kurtar beni'),
            Text(
              s.urgent.map(b.label).join(' · '),
              style: body(15, tone(context)),
            ),
            gap(10),
            for (final r in rescue.take(3)) ...[
              rowRecipe(
                r,
                () => details(r),
                '${r.minutes} dk · ${r.missing(s.available).length} eksik',
              ),
              gap(10),
            ],
          ],
        ],
        gap(22),
        if (s.pantry.isNotEmpty)
          Row(
            children: [
              Expanded(
                child: Text(
                  '${s.pantry.length} malzeme seçildi',
                  style: body(14, muted),
                ),
              ),
              TextButton(
                onPressed: () {
                  s.pantry.clear();
                  s.expiry.clear();
                  s.save();
                },
                child: const Text('Temizle'),
              ),
            ],
          ),
        if (s.vegetarian || s.quick)
          Text(
            [
              if (s.vegetarian) 'Vejetaryen',
              if (s.quick) '30 dk altı',
            ].join('  ·  '),
            style: body(14, tone(context)),
          ),
        if (tracked.isNotEmpty) ...[
          gap(12),
          panel(
            Text(
              'Stok takibi · ${tracked.map(b.label).join(', ')}\nBu malzemeleri dolapta takip edebilirsin. Henüz tarif eşleşmelerine dahil değiller.',
              style: body(14, muted),
            ),
          ),
        ],
        if (matches.isEmpty && tracked.isEmpty) ...[
          gap(12),
          panel(
            Column(
              children: [
                glyph('pantry', size: 48, color: tone(context)),
                gap(13),
                Text(
                  s.pantry.isEmpty
                      ? 'İlk malzemeni seç'
                      : 'Tercihlerine uygun tarif bulunamadı',
                  style: serif(25),
                  textAlign: TextAlign.center,
                ),
                gap(9),
                if (s.pantry.isEmpty)
                  Text(
                    'Üç malzeme seçerek ilk mutfak görevini tamamlayabilirsin.',
                    textAlign: TextAlign.center,
                    style: body(14, muted),
                  )
                else
                  TextButton(
                    onPressed: () => open(context, Preferences(s)),
                    child: const Text('Tercihlerimi düzenle'),
                  ),
              ],
            ),
            pad: 25,
            color: wash(MFColors.bright, .07),
          ),
        ],
        for (final group in [ready, rest])
          if (group.isNotEmpty) ...[
            heading(
              group == ready
                  ? 'Elindekilerle pişir'
                  : 'Eksik malzemeli tarifler',
            ),
            for (final r in group) ...[
              rowRecipe(
                r,
                () => details(r),
                group == ready
                    ? 'Tam eşleşme · ${r.minutes} dk'
                    : 'Eksik: ${r.missing(s.available).map(b.label).join(', ')}',
              ),
              gap(12),
            ],
          ],
      ],
      id: 'pantry',
      bottom: 128,
    );
  }

  @override
  Widget build(BuildContext c) {
    final tabs = [
      explore,
      archive,
      pantry,
      () => Compare(
        b,
        s,
        left,
        right,
        (a, z) => setState(() {
          left = a;
          right = z;
        }),
      ),
    ];
    return PopScope(
      canPop: index == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) {
          if (index == 1 && search.text.isNotEmpty) {
            setState(search.clear);
          } else {
            go(0);
          }
        }
      },
      child: Scaffold(
        extendBody: true,
        bottomNavigationBar: MediaQuery.viewInsetsOf(c).bottom == 0
            ? SafeArea(
                top: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(14, 0, 14, 10),
                  child: Center(
                    heightFactor: 1,
                    child: ConstrainedBox(
                      constraints: const BoxConstraints(maxWidth: 680),
                      child: dock(c),
                    ),
                  ),
                ),
              )
            : null,
        body: SafeArea(
          bottom: false,
          child: limit(
            Stack(
              fit: StackFit.expand,
              children: [
                AnimatedSwitcher(
                  duration: pace(c, 220),
                  switchInCurve: Curves.easeOutCubic,
                  switchOutCurve: Curves.easeOut,
                  transitionBuilder: (child, a) => FadeTransition(
                    opacity: a,
                    child: SlideTransition(
                      position: Tween(
                        begin: Offset(index > previous ? 0.055 : -.055, 0),
                        end: Offset.zero,
                      ).animate(a),
                      child: child,
                    ),
                  ),
                  layoutBuilder: (child, old) => Stack(
                    fit: StackFit.expand,
                    children: [
                      for (final w in old)
                        IgnorePointer(
                          child: HeroMode(enabled: false, child: w),
                        ),
                      ?child,
                    ],
                  ),
                  child: KeyedSubtree(
                    key: ValueKey(index),
                    child: tabs[index](),
                  ),
                ),
                if (index == 1 && MediaQuery.viewInsetsOf(c).bottom == 0)
                  Positioned(
                    right: 0,
                    top: 205,
                    child: GestureDetector(
                      onHorizontalDragEnd: (e) {
                        if ((e.primaryVelocity ?? 0) < 0) categories();
                      },
                      onTap: categories,
                      child: Container(
                        width: 25,
                        height: 104,
                        alignment: Alignment.centerRight,
                        color: Colors.transparent,
                        child: Container(
                          width: 12,
                          height: 78,
                          decoration: BoxDecoration(
                            color: tone(c),
                            borderRadius: const BorderRadius.horizontal(
                              left: Radius.circular(10),
                            ),
                          ),
                          child: const Icon(
                            CupertinoIcons.chevron_left,
                            size: 11,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget dock(BuildContext c) => glass(
    c,
    Padding(
      padding: const EdgeInsets.all(6),
      child: Stack(
        children: [
          Positioned.fill(
            child: AnimatedAlign(
              duration: pace(c, 340),
              curve: Curves.easeOutCubic,
              alignment: Alignment(-1 + index * 2 / 3, 0),
              child: FractionallySizedBox(
                widthFactor: .25,
                heightFactor: 1,
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    color: wash(MFColors.bright, .4),
                    borderRadius: rad(28),
                  ),
                ),
              ),
            ),
          ),
          Row(
            children: [
              for (int i = 0; i < 4; i++)
                Expanded(
                  child: Semantics(
                    selected: i == index,
                    child: Press(
                      Container(
                        constraints: const BoxConstraints(minHeight: 58),
                        padding: const EdgeInsets.symmetric(
                          vertical: 6,
                          horizontal: 2,
                        ),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            AnimatedScale(
                              duration: pace(c),
                              scale: i == index ? 1.09 : 1,
                              child: glyph(
                                ['discover', 'recipes', 'pantry', 'compare'][i],
                                color: i == index ? tone(c) : muted,
                                size: 23,
                              ),
                            ),
                            gap(4),
                            FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Text(
                                [
                                  'Keşfet',
                                  'Tarifler',
                                  'Mutfağım',
                                  'Karşılaştır',
                                ][i],
                                style: body(
                                  11.5,
                                  i == index ? tone(c) : muted,
                                  FontWeight.w700,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                      () => go(i),
                    ),
                  ),
                ),
            ],
          ),
        ],
      ),
    ),
  );
}

Widget meta(IconData icon, String text, [Color? color]) => Row(
  mainAxisSize: MainAxisSize.min,
  children: [
    Icon(icon, size: 16, color: color),
    gap(6),
    Flexible(child: Text(text, style: body(13, color ?? muted))),
  ],
);
Widget rowRecipe(Recipe r, VoidCallback tap, String subtitle) => Press(
  panel(
    Row(
      children: [
        photo('food_${r.id}', width: 80, height: 80, radius: 17),
        gap(14),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(r.name, style: body(16, ink, FontWeight.w700)),
              gap(6),
              Text(subtitle, style: body(13, muted)),
            ],
          ),
        ),
        gap(6),
        Icon(CupertinoIcons.chevron_right, size: 17, color: muted),
      ],
    ),
    pad: 12,
  ),
  tap,
);
Widget bar(BuildContext c, double v, [Color? color]) =>
    TweenAnimationBuilder<double>(
      duration: pace(c, 380),
      curve: Curves.easeOutCubic,
      tween: Tween(end: v),
      builder: (_, value, _) => LinearProgressIndicator(
        value: value,
        borderRadius: rad(6),
        minHeight: 6,
        backgroundColor: line,
        color: color ?? MFColors.bright,
      ),
    );

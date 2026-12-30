part of 'tarif_kutusu.dart';

class Welcome extends StatefulWidget {
  final Book book;
  final AppStore store;
  final bool editing, creating;
  const Welcome(
    this.book,
    this.store, {
    this.editing = false,
    this.creating = false,
    super.key,
  });
  @override
  State<Welcome> createState() => _WelcomeState();
}

class _WelcomeState extends State<Welcome> {
  AppStore get store => widget.store;
  late bool dark = store.dark, quick = store.quick, veg = store.vegetarian;
  late int tint = sealNames.indexOf(store.seal).clamp(0, 3);
  late Set<String> tastes = {...store.tastes};
  int stage = 0;
  bool busy = false;
  late int avatar = store.avatar;
  late bool large = store.largeText, shake = store.shake;
  late final hearts = {...store.favorites};
  late final name = TextEditingController(
    text: store.name == 'Aşçı' ? '' : store.name,
  );
  final query = TextEditingController();
  @override
  void dispose() {
    query.dispose();
    name.dispose();
    super.dispose();
  }

  void changeStage(int n) {
    FocusScope.of(context).unfocus();
    setState(() => stage = n);
  }

  Future<void> finish({bool skip = false}) async {
    if (busy) return;
    if (skip && (widget.editing || widget.creating)) {
      Navigator.pop(context);
      return;
    }
    if (!skip) {
      store.name = name.text.trim().isEmpty ? 'Aşçı' : name.text.trim();
      store.avatar = avatar;
      store.largeText = large;
      store.shake = shake;
      store.favorites = hearts;
      store.dark = dark;
      store.seal = sealNames[tint];
      store.quick = quick;
      store.vegetarian = veg;
      store.tastes = tastes;
      store.personalizationRevision++;
      store.save();
    }
    if (widget.creating) {
      setState(() => busy = true);
      await store.flush();
      if (!mounted) return;
      if (store.saveError != null) {
        setState(() => busy = false);
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text(store.saveError!)));
        return;
      }
      await store.completeIntro();
      if (mounted) await Household._of(context)?.switchUser(store.profileId);
    } else if (widget.editing) {
      Navigator.pop(context);
    } else {
      store.completeIntro();
    }
  }

  @override
  Widget build(BuildContext c) {
    final paper = dark ? const Color(0xff10141b) : const Color(0xfff0f2f6);
    final card = dark ? const Color(0xff222a35) : const Color(0xfffbfcfe);
    final fg = dark ? const Color(0xfff0f3f7) : const Color(0xff141d2b);
    final detail = dark ? const Color(0xffb7c1d4) : const Color(0xff536074);
    final colors = dark ? nightPalette : palette;
    final accent = colors[tint];
    final short = MediaQuery.sizeOf(c).height < 760;
    final candidates = widget.book.recipes.where(
      (r) => (!quick || r.minutes < 30) && (!veg || r.vegetarian),
    );
    final results = candidates
        .where((r) => tastes.isEmpty || tastes.contains(r.category))
        .toList();
    final preview = (results.isEmpty ? candidates : results).firstWhere(
      (r) => const {
        'pankek',
        'spagetti',
        'yunan',
        'muhallebi',
        'menemen',
        'humus',
        'waffle',
      }.contains(r.id),
      orElse: () => results.isEmpty ? candidates.first : results.first,
    );
    final categories = {for (final r in widget.book.recipes) r.category};
    Widget chip(
      String text,
      bool selected,
      VoidCallback onTap, {
      IconData? icon,
    }) => Semantics(
      selected: selected,
      child: Press(
        AnimatedContainer(
          constraints: const BoxConstraints(minHeight: 49),
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
          duration: pace(c),
          decoration: BoxDecoration(
            color: selected ? accent : card,
            borderRadius: rad(19),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              if (icon != null) ...[
                Icon(icon, size: 17, color: selected ? paper : fg),
                gap(7),
              ],
              Flexible(
                child: Text(text, style: body(14, selected ? paper : fg)),
              ),
            ],
          ),
        ),
        () {
          HapticFeedback.selectionClick();
          setState(onTap);
        },
      ),
    );
    Widget sub(String text) => Padding(
      padding: const EdgeInsets.only(top: 22, bottom: 12),
      child: Text(text, style: body(16, fg, FontWeight.w700)),
    );
    Widget swatch(int i) => Expanded(
      child: Semantics(
        selected: i == tint,
        child: Press(
          AnimatedContainer(
            height: 58,
            duration: pace(c),
            padding: const EdgeInsets.all(5),
            decoration: BoxDecoration(
              borderRadius: rad(24),
              border: Border.all(
                color: i == tint ? accent : Colors.transparent,
                width: 2,
              ),
            ),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: colors[i],
                borderRadius: rad(17),
              ),
              child: i == tint
                  ? Icon(CupertinoIcons.check_mark, color: paper)
                  : null,
            ),
          ),
          () {
            HapticFeedback.selectionClick();
            setState(() => tint = i);
          },
          label: sealLabels[i],
        ),
      ),
    );
    final dishes = widget.book.search(query.text, {}).toList();
    int rank(Recipe r) =>
        (results.contains(r) ? 0 : 2) +
        (store.favorites.contains(r.id) ? 0 : 1);
    dishes.sort((a, b) {
      final cmp = rank(a) - rank(b);
      return cmp == 0
          ? widget.book.recipes.indexOf(a) - widget.book.recipes.indexOf(b)
          : cmp;
    });
    Widget field(TextEditingController controller, String hint, bool find) =>
        TextField(
          controller: controller,
          maxLength: find ? null : 32,
          style: body(16, fg),
          cursorColor: accent,
          decoration: InputDecoration(
            filled: true,
            fillColor: card,
            hintText: hint,
            hintStyle: body(15, detail),
            counterStyle: body(12, detail),
            prefixIcon: Icon(
              find ? CupertinoIcons.search : CupertinoIcons.person,
              color: accent,
            ),
            suffixIcon: find && query.text.isNotEmpty
                ? IconButton(
                    tooltip: 'Aramayı temizle',
                    onPressed: () {
                      setState(query.clear);
                    },
                    icon: Icon(CupertinoIcons.xmark_circle, color: accent),
                  )
                : null,
          ),
          onChanged: (_) => setState(() {}),
        );
    List<Widget> identityPage() => [
      Text('Kim pişiriyor?', style: serif(38, color: fg)),
      gap(13),
      Container(
        padding: const EdgeInsets.all(20),
        decoration: BoxDecoration(borderRadius: rad(27), color: card),
        child: Row(
          children: [
            AnimatedSwitcher(
              duration: pace(c),
              child: KeyedSubtree(
                key: ValueKey(avatar),
                child: avatarArt(avatar, 68),
              ),
            ),
            gap(16),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('AŞÇI KARTI', style: body(12, accent, FontWeight.w800)),
                  gap(6),
                  Text(
                    name.text.trim().isEmpty ? 'Aşçı' : name.text.trim(),
                    style: serif(28, color: fg),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      gap(16),
      field(name, 'Görünen ad', false),
      sub('Profil simgesi'),
      Wrap(
        spacing: 8,
        runSpacing: 8,
        children: [
          for (int i = 0; i < avatarLabels.length; i++)
            Semantics(
              selected: i == avatar,
              child: Press(
                AnimatedContainer(
                  duration: pace(c),
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: card,
                    border: Border.all(
                      color: avatar == i ? accent : Colors.transparent,
                      width: 2,
                    ),
                    borderRadius: rad(19),
                  ),
                  child: SizedBox.square(
                    dimension: 37,
                    child: Center(child: avatarArt(i, 37)),
                  ),
                ),
                () {
                  HapticFeedback.selectionClick();
                  setState(() => avatar = i);
                },
                label: avatarLabels[i],
              ),
            ),
        ],
      ),
      sub('Mutfakta nasıl rahat edersin?'),
      Wrap(
        spacing: 9,
        runSpacing: 9,
        children: [
          chip('Büyük adım yazıları', large, () => large = !large),
          chip('Sallayarak tarif seç', shake, () => shake = !shake),
        ],
      ),
      gap(14),
      Text(
        'Daha sonra Profilim’den başka bir aşçı ekleyebilirsin.',
        style: body(14, detail),
      ),
    ];
    List<Widget> favoritePage() => [
      Text('En sevdiğin yemekler', style: serif(35, color: fg)),
      gap(7),
      Text(
        'Dokunduğun tarifler favorilerine eklenir. Önerilerin, tercihlerine uyan favorilerle başlar.',
        style: body(15, detail),
      ),
      gap(16),
      field(query, 'Tarif veya malzeme ara', true),
      gap(13),
      if (dishes.isEmpty) Text('Eşleşen tarif yok.', style: body(15, detail)),
      for (final r in dishes) ...[
        Semantics(
          selected: hearts.contains(r.id),
          child: Press(
            AnimatedContainer(
              duration: pace(c),
              padding: const EdgeInsets.all(9),
              decoration: BoxDecoration(
                borderRadius: rad(22),
                color: card,
                border: Border.all(
                  color: hearts.contains(r.id) ? accent : Colors.transparent,
                  width: 1.6,
                ),
              ),
              child: Row(
                children: [
                  photo('food_${r.id}', height: 65, width: 65, radius: 15),
                  gap(12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(r.name, style: body(16, fg, FontWeight.w700)),
                        gap(4),
                        Text(
                          '${r.category} · ${r.minutes} dk',
                          style: body(13, detail),
                        ),
                      ],
                    ),
                  ),
                  gap(7),
                  Icon(
                    hearts.contains(r.id)
                        ? CupertinoIcons.heart_fill
                        : CupertinoIcons.heart,
                    color: accent,
                  ),
                  gap(6),
                ],
              ),
            ),
            () {
              HapticFeedback.selectionClick();
              setState(() {
                if (!hearts.remove(r.id)) {
                  hearts.add(r.id);
                }
              });
            },
            label: 'Favori seçimi',
          ),
        ),
        gap(10),
      ],
    ];
    final top = Row(
      children: [
        if (stage > 0)
          circle(
            CupertinoIcons.chevron_back,
            'Geri',
            () => changeStage(stage - 1),
            bg: card,
            fg: fg,
          )
        else
          brand(36),
        gap(10),
        Expanded(
          child: Text('TarifKutusu', style: body(17, fg, FontWeight.w800)),
        ),
        Press(
          Container(
            alignment: Alignment.center,
            constraints: const BoxConstraints(minWidth: 52, minHeight: 48),
            child: Text(
              widget.editing || widget.creating ? 'Vazgeç' : 'Atla',
              style: body(15, detail),
            ),
          ),
          () => finish(skip: true),
        ),
      ],
    );
    return PopScope(
      canPop: stage == 0,
      onPopInvokedWithResult: (popped, _) {
        if (!popped && stage > 0) {
          changeStage(stage - 1);
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value: dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark,
        child: Scaffold(
          backgroundColor: paper,
          body: SafeArea(
            child: limit(
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 22),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    gap(5),
                    top,
                    gap(10),
                    ClipRRect(
                      borderRadius: rad(4),
                      child: LinearProgressIndicator(
                        value: (stage + 1) / 4,
                        backgroundColor: accent.withValues(alpha: .14),
                        color: accent,
                        minHeight: 3,
                      ),
                    ),
                    Expanded(
                      child: AnimatedSwitcher(
                        duration: pace(c, 250),
                        child: ListView(
                          key: ValueKey(stage),
                          keyboardDismissBehavior:
                              ScrollViewKeyboardDismissBehavior.onDrag,
                          physics: bounce,
                          padding: const EdgeInsets.symmetric(vertical: 18),
                          children: stage == 1
                              ? identityPage()
                              : stage == 3
                              ? favoritePage()
                              : stage == 0
                              ? [
                                  if (!short) gap(10),
                                  _DishFan(tint, accent, short: short),
                                  gap(short ? 14 : 26),
                                  Text(
                                    'Sofranı kur.',
                                    style: serif(43, color: fg),
                                  ),
                                  gap(5),
                                  Text(
                                    'Önce mutfağının ışığını ve rengini seç.',
                                    style: body(16, detail, FontWeight.w500),
                                  ),
                                  sub('Görünüm'),
                                  Row(
                                    children: [
                                      Expanded(
                                        child: chip(
                                          'Açık',
                                          !dark,
                                          () => dark = false,
                                          icon: CupertinoIcons.sun_max,
                                        ),
                                      ),
                                      gap(10),
                                      Expanded(
                                        child: chip(
                                          'Koyu',
                                          dark,
                                          () => dark = true,
                                          icon: CupertinoIcons.moon,
                                        ),
                                      ),
                                    ],
                                  ),
                                  sub('Vurgu rengi  ·  ${sealLabels[tint]}'),
                                  Row(
                                    children: [
                                      for (int i = 0; i < 4; i++) swatch(i),
                                    ],
                                  ),
                                ]
                              : [
                                  Text(
                                    'Ne pişirelim?',
                                    style: serif(37, color: fg),
                                  ),
                                  gap(8),
                                  Text(
                                    'Sevdiklerini öne al. Tüm tarifler yine elinin altında.',
                                    style: body(15, detail, FontWeight.w500),
                                  ),
                                  gap(18),
                                  Container(
                                    decoration: BoxDecoration(
                                      color: card,
                                      borderRadius: rad(24),
                                    ),
                                    padding: const EdgeInsets.all(12),
                                    child: Row(
                                      children: [
                                        AnimatedSwitcher(
                                          duration: pace(c),
                                          child: KeyedSubtree(
                                            key: ValueKey(preview.id),
                                            child: photo(
                                              'food_${preview.id}',
                                              width: 76,
                                              height: 76,
                                              radius: 18,
                                            ),
                                          ),
                                        ),
                                        gap(14),
                                        Expanded(
                                          child: Semantics(
                                            liveRegion: true,
                                            child: Column(
                                              crossAxisAlignment:
                                                  CrossAxisAlignment.start,
                                              children: [
                                                Text(
                                                  results.isEmpty
                                                      ? 'Başka bir öneri'
                                                      : '${results.length} tarif uygun',
                                                  style: body(13, accent),
                                                ),
                                                gap(3),
                                                Text(
                                                  preview.name,
                                                  style: body(
                                                    16,
                                                    fg,
                                                    FontWeight.w700,
                                                  ),
                                                ),
                                                Text(
                                                  '${preview.minutes} dk',
                                                  style: body(13, detail),
                                                ),
                                              ],
                                            ),
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                  sub('Sık pişirdiklerin'),
                                  Wrap(
                                    spacing: 9,
                                    runSpacing: 9,
                                    children: [
                                      for (final cat in categories)
                                        chip(cat, tastes.contains(cat), () {
                                          if (!tastes.remove(cat)) {
                                            tastes.add(cat);
                                          }
                                        }),
                                    ],
                                  ),
                                  sub('Öneri tercihlerin'),
                                  Wrap(
                                    spacing: 9,
                                    runSpacing: 9,
                                    children: [
                                      chip(
                                        '30 dk altı',
                                        quick,
                                        () => quick = !quick,
                                      ),
                                      chip('Vejetaryen', veg, () => veg = !veg),
                                    ],
                                  ),
                                  if (results.isEmpty) ...[
                                    gap(12),
                                    Text(
                                      'Bu kategorilerde uygun tarif bulamadık. Diğer kategorileri de göstereceğiz.',
                                      style: body(14, detail),
                                    ),
                                  ],
                                ],
                        ),
                      ),
                    ),
                    if (stage == 3)
                      Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Semantics(
                          liveRegion: true,
                          child: Text(
                            '${hearts.length} favori seçildi',
                            style: body(14, accent),
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ),
                    gap(8),
                    Press(
                      AnimatedContainer(
                        duration: pace(c),
                        alignment: Alignment.center,
                        constraints: const BoxConstraints(minHeight: 58),
                        padding: const EdgeInsets.all(14),
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: rad(23),
                        ),
                        child: Text(
                          stage == 3
                              ? (widget.editing ? 'Kaydet' : 'Keşfetmeye başla')
                              : 'Devam et',
                          style: body(16, paper, FontWeight.w700),
                        ),
                      ),
                      () {
                        if (stage == 3) {
                          finish();
                        } else {
                          changeStage(stage + 1);
                        }
                      },
                    ),
                    gap(15),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _DishFan extends StatelessWidget {
  final int selected;
  final Color accent;
  final bool short;
  const _DishFan(this.selected, this.accent, {required this.short});
  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (c, constraints) {
      final d = math.min(constraints.maxWidth * .51, short ? 125.0 : 195.0);
      const ids = ['pankek', 'yunan', 'muhallebi', 'spagetti'];
      return ExcludeSemantics(
        child: SizedBox(
          height: d * 1.18,
          child: Stack(
            alignment: Alignment.center,
            children: [
              for (final i in [-1, 1, 0])
                Transform.translate(
                  offset: Offset(i * d * .59, i == 0 ? 0 : 9),
                  child: Transform.rotate(
                    angle: i * .23,
                    child: AnimatedSwitcher(
                      duration: pace(c, 410),
                      switchInCurve: Curves.easeOutCubic,
                      transitionBuilder: (child, a) => ScaleTransition(
                        scale: a.drive(Tween(begin: .85, end: 1.0)),
                        child: FadeTransition(opacity: a, child: child),
                      ),
                      child: Container(
                        key: ValueKey(selected),
                        padding: const EdgeInsets.all(5),
                        width: i == 0 ? d : d * .73,
                        height: i == 0 ? d : d * .73,
                        decoration: BoxDecoration(
                          color: const Color(0xfff8fafc),
                          shape: BoxShape.circle,
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: .16),
                              blurRadius: 16,
                              offset: const Offset(0, 9),
                            ),
                          ],
                        ),
                        child: photo(
                          'food_${ids[(selected + i) % 4]}',
                          radius: 500,
                        ),
                      ),
                    ),
                  ),
                ),
              Positioned(
                bottom: 1,
                child: Container(
                  width: 39,
                  height: 39,
                  padding: const EdgeInsets.all(7),
                  decoration: BoxDecoration(
                    color: accent,
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    const [
                      CupertinoIcons.star,
                      CupertinoIcons.tree,
                      CupertinoIcons.heart,
                      CupertinoIcons.compass,
                    ][selected],
                    size: 21,
                    color: accent.computeLuminance() < .4
                        ? Colors.white
                        : Colors.black87,
                  ),
                ),
              ),
            ],
          ),
        ),
      );
    },
  );
}

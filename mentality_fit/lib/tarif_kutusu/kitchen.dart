part of 'tarif_kutusu.dart';

const swaps = <String, String>{
  'Eggplant': 'Kabak daha çabuk yumuşar. Pişirme süresini kısalt.',
  'Tomato': 'Rendelenmiş domates yerine sade domates püresi kullan.',
  'Onion': 'Arpacık soğanı ya da pırasanın beyaz kısmı da olur.',
  'Beef': 'Bitkisel bir iç için haşlanmış yeşil mercimek kullan.',
  'Lentils': 'Sarı mercimeği benzer şekilde pişirebilirsin.',
  'Chickpeas': 'Haşlanmış kuru fasulye de püreye ve pilava yakışır.',
  'Spinach': 'Pazının yapraklarını ince doğra. Kalın sapları önce pişir.',
  'Bulgur': 'Pirinç kullanırsan su oranını pirince göre ayarla.',
  'Pepper': 'Kapya biber daha tatlı bir sonuç verir.',
  'Oil': 'Sote için ayçiçek yağı da kullanabilirsin.',
  'Stock': 'Su ve taze otlarla daha hafif bir tat elde edersin.',
  'Egg': 'Pankekte öğütülmüş keten tohumunu suyla bekleterek bağlayıcı yapabilirsin. Menemen için aynı sonucu vermez.',
  'Oat': 'İnce yulaf unu pankekte daha pürüzsüz bir doku verir.',
  'Banana': 'Pankek harcında koyu kıvamlı elma püresi deneyebilirsin.',
  'Yogurt': 'Süzme yoğurdu biraz suyla açabilirsin.',
  'Berry': 'Dilimlenmiş muz veya şeftali kullan.',
  'Nut': 'Kavrulmuş kabak çekirdeği de çıtırlık verir.',
  'Cucumber': 'Cacıkta rendelenmiş turp daha keskin bir tat verir.',
  'Lemon': 'Salatada az miktarda elma sirkesi kullanabilirsin.',
  'Tahini': 'Zeytinyağı ve biraz suyla tahinsiz bir nohut ezmesi yap.',
  'Garlic': 'Bir tutam sarımsak tozu kullan.',
  'Mint': 'Dereotu daha yumuşak bir aroma verir.',
  'Carrot': 'Küp doğranmış bal kabağı da çorbayı koyulaştırır.',
  'Peas': 'Çorbada sakız kabağı kullanıp suyu azalt.',
  'Potato': 'Çorbada birkaç kaşık haşlanmış pirinç de kıvam verir.',
  'Pasta': 'Kalem makarna ya da linguine kullan.',
  'Rice': 'Dolma ve pilavda iri bulgur kullanıp suyu ayarla.',
  'Zucchini': 'Rendelenmiş havuçla dene. Harcın kıvamını kontrol et.',
  'Flour': 'Pudingde daha az miktarda mısır nişastası kullanabilirsin.',
  'Mushroom': 'İstiridye mantarını şeritlere ayırarak sotele.',
  'Milk': 'Şekersiz yulaf içeceğiyle kıvam biraz değişir.',
  'Sugar': 'Tatlılığı azaltmak için şekeri kademeli ekle.',
  'Chocolate': 'Sütlü çikolata ekleyeceksen şeker miktarını azalt.',
  'Cocoa': 'Biraz daha bitter çikolata ekleyip şekeri azalt.',
  'Apple': 'Sert armut kullanıp fırında daha erken kontrol et.',
  'Cinnamon': 'Bir tutam kakuleyle farklı bir aroma kat.',
  'Herbs': 'Taze dereotu kullanabilirsin.',
  'Basil': 'Taze fesleğen yerine az miktarda kuru fesleğen ekle.',
  'Rosemary': 'Kekik de fırın patatese yakışır.',
  'Bell': 'İçi geniş kapya biberleri ikiye bölerek doldurabilirsin.',
};

class Fridge extends StatefulWidget {
  final Book b;
  final AppStore s;
  const Fridge(this.b, this.s, {super.key});
  @override
  State<Fridge> createState() => _FridgeState();
}

class _FridgeState extends State<Fridge> {
  final pager = PageController(keepPage: false);
  final search = TextEditingController();
  final groupsScroll = ScrollController();
  int shelf = 0;
  String query = '';
  String group = 'Tümü';
  @override
  void dispose() {
    search.dispose();
    groupsScroll.dispose();
    pager.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    final b = widget.b, s = widget.s;
    final groups = <String>{
      'Tümü',
      for (final f in b.foods.keys)
        if (f != 'Water') b.foods[f]['shelf'],
    };
    final all = b.foods.keys
        .where(
          (f) =>
              f != 'Water' &&
              (group == 'Tümü' || b.foods[f]['shelf'] == group) &&
              fold(b.label(f)).contains(fold(query)),
        )
        .toList();
    final pages = (all.length / 6).ceil();
    final big = MediaQuery.textScalerOf(c).scale(14) > 17;
    void turn(int n) {
      if (still(c)) {
        pager.jumpToPage(n);
      } else {
        pager.animateToPage(
          n,
          duration: pace(c, 340),
          curve: Curves.easeOutCubic,
        );
      }
    }

    Widget item(String f) {
      final has = s.pantry.contains(f);
      Widget face() => Semantics(
        selected: has,
        child: Press(
          AnimatedContainer(
            duration: pace(c),
            margin: const EdgeInsets.symmetric(horizontal: 3),
            padding: const EdgeInsets.symmetric(vertical: 5),
            decoration: BoxDecoration(
              color: has ? wash(MFColors.bright, .21) : Colors.transparent,
              borderRadius: rad(18),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    glyph(f, size: 33, color: tone(c)),
                    if (has)
                      Positioned(
                        right: -15,
                        top: -3,
                        child: Icon(
                          CupertinoIcons.check_mark_circled_solid,
                          color: tone(c),
                          size: 16,
                        ),
                      ),
                  ],
                ),
                gap(5),
                Text(
                  b.label(f),
                  style: body(13),
                  maxLines: big ? 4 : 3,
                  overflow: TextOverflow.ellipsis,
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          ),
          () => feedback(c, s, () => s.selectFood(f)),
        ),
      );
      return Expanded(
        child: LongPressDraggable<String>(
          data: f,
          maxSimultaneousDrags: has ? 0 : 1,
          feedback: Material(
            type: MaterialType.transparency,
            child: panel(
              glyph(f, size: 42, color: tone(c)),
              radius: 36,
              pad: 12,
            ),
          ),
          childWhenDragging: Opacity(opacity: .2, child: face()),
          child: face(),
        ),
      );
    }

    return Column(
      children: [
        Row(
          children: [
            Expanded(child: Text('Dolap', style: serif(27))),
            if (pages > 0)
              Text(
                '${math.min(shelf + 1, pages)} / $pages',
                style: body(13, muted),
              ),
            gap(8),
            circle(
              CupertinoIcons.chevron_left,
              'Önceki raf',
              shelf > 0 ? () => turn(shelf - 1) : null,
            ),
            gap(5),
            circle(
              CupertinoIcons.chevron_right,
              'Sonraki raf',
              shelf + 1 < pages ? () => turn(shelf + 1) : null,
            ),
          ],
        ),
        gap(10),
        TextField(
          controller: search,
          decoration: InputDecoration(
            suffixIcon: query.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Aramayı temizle',
                    icon: const Icon(CupertinoIcons.xmark_circle_fill),
                    onPressed: () {
                      search.clear();
                      if (pager.hasClients) pager.jumpToPage(0);
                      setState(() {
                        query = '';
                        shelf = 0;
                      });
                    },
                  ),
            hintText: 'Rafta ara',
            prefixIcon: const Icon(CupertinoIcons.search),
          ),
          onChanged: (v) {
            if (groupsScroll.hasClients) groupsScroll.jumpTo(0);
            if (pager.hasClients) pager.jumpToPage(0);
            setState(() {
              shelf = 0;
              query = v;
              if (v.isNotEmpty) group = 'Tümü';
            });
          },
        ),
        gap(12),
        SingleChildScrollView(
          controller: groupsScroll,
          scrollDirection: Axis.horizontal,
          child: Row(
            children: [
              for (final tag in groups)
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: choice(c, tag, group == tag, () {
                    search.clear();
                    query = '';
                    FocusScope.of(c).unfocus();
                    if (pager.hasClients) pager.jumpToPage(0);
                    setState(() {
                      shelf = 0;
                      group = tag;
                    });
                  }),
                ),
            ],
          ),
        ),
        gap(9),
        if (pages == 0)
          Text('Malzeme bulunamadı', style: body(15))
        else
          Container(
            decoration: BoxDecoration(
              borderRadius: rad(25),
              gradient: LinearGradient(
                begin: Alignment.topCenter,
                end: Alignment.bottomCenter,
                colors: [wash(MFColors.bright, .17), snow, wash(MFColors.bright, .12)],
              ),
              border: Border.all(color: line),
            ),
            clipBehavior: Clip.antiAlias,
            height: big ? 218 + MediaQuery.textScalerOf(c).scale(13) * 11 : 283,
            child: PageView.builder(
              controller: pager,
              itemCount: pages,
              onPageChanged: (i) => setState(() => shelf = i),
              itemBuilder: (c, n) => Column(
                children: [
                  for (int j = 0; j < 2; j++) ...[
                    Expanded(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          for (
                            int i = 6 * n + 3 * j;
                            i < 6 * n + 3 * j + 3;
                            i++
                          )
                            if (i < all.length)
                              item(all[i])
                            else
                              const Spacer(),
                        ],
                      ),
                    ),
                    Container(
                      height: 10,
                      margin: const EdgeInsets.fromLTRB(9, 0, 9, 6),
                      decoration: BoxDecoration(
                        borderRadius: rad(6),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [snow, line, muted.withValues(alpha: .45)],
                        ),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: .14),
                            blurRadius: 8,
                            offset: const Offset(0, 5),
                          ),
                        ],
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
      ],
    );
  }
}

void datePanel(BuildContext c, Book b, AppStore s) {
  sheet(
    c,
    ListenableBuilder(
      listenable: s,
      builder: (ctx, _) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text('Son kullanma tarihleri', style: serif(30)),
          gap(9),
          Text(
            'Ambalajdaki tarihi seç. Son üç güne girenler Kurtar beni bölümünde görünür. Tarihi geçenler hazır sayılmaz.',
            style: body(14, muted),
          ),
          gap(14),
          for (final f in s.pantry) ...[
            Row(
              children: [
                Expanded(
                  child: Press(
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(b.label(f), style: body(16)),
                          Text(
                            s.expiry[f]?.split('-').reversed.join('.') ??
                                'Tarih seç',
                            style: body(14, tone(ctx)),
                          ),
                        ],
                      ),
                    ),
                    () async {
                      final now = DateTime.now();
                      final date = await showDatePicker(
                        context: ctx,
                        useRootNavigator: false,
                        initialDate:
                            DateTime.tryParse(s.expiry[f] ?? '') ?? now,
                        firstDate: DateTime(now.year - 10),
                        lastDate: DateTime(now.year + 15),
                      );
                      if (date != null && s.pantry.contains(f)) {
                        s.expiry[f] = AppStore.day(date);
                        s.save();
                      }
                    },
                  ),
                ),
                if (s.expiry.containsKey(f))
                  IconButton(
                    tooltip: 'Tarihi sil',
                    icon: const Icon(CupertinoIcons.xmark_circle),
                    onPressed: () {
                      s.expiry.remove(f);
                      s.save();
                    },
                  ),
              ],
            ),
            Divider(height: 1, color: line),
          ],
        ],
      ),
    ),
  );
}

class Shopping extends StatelessWidget {
  final Book b;
  final AppStore s;
  const Shopping(this.b, this.s, {super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: s,
    builder: (c, _) => page('Alışveriş listesi', [
      Text(
        '${s.shopping.length - s.bought.length} malzeme kaldı',
        style: serif(32),
      ),
      gap(10),
      Text(
        'Tariflerden eksikleri ekle. Aldıklarını işaretleyip tepsiye taşı.',
        style: body(15, muted),
      ),
      gap(20),
      if (s.shopping.isNotEmpty) bar(c, s.bought.length / s.shopping.length),
      gap(14),
      for (final f in s.shopping) ...[
        panel(
          Row(
            children: [
              Expanded(
                child: Press(
                  Row(
                    children: [
                      Icon(
                        s.bought.contains(f)
                            ? CupertinoIcons.check_mark_circled_solid
                            : CupertinoIcons.circle,
                        color: tone(c),
                      ),
                      gap(12),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.symmetric(vertical: 14),
                          child: Text(
                            b.label(f),
                            style: body(16).copyWith(
                              decoration: s.bought.contains(f)
                                  ? TextDecoration.lineThrough
                                  : null,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  () {
                    if (!s.bought.add(f)) s.bought.remove(f);
                    s.save();
                  },
                ),
              ),
              IconButton(
                tooltip: 'Listeden çıkar',
                onPressed: () {
                  s.shopping.remove(f);
                  s.bought.remove(f);
                  s.save();
                },
                icon: const Icon(CupertinoIcons.minus_circle),
              ),
            ],
          ),
          pad: 9,
        ),
        gap(9),
      ],
      if (s.bought.isNotEmpty)
        action(c, 'Aldıklarımı tepsiye taşı', () {
          for (final f in s.bought) {
            s.expiry.remove(f);
            s.pantry.add(f);
            s.shopping.remove(f);
          }
          s.bought.clear();
          if (s.pantry.length >= 3) {
            s.tasks.add('pantry-basics');
            s.award();
          }
          s.save();
          Navigator.pop(c);
        }),
      heading('Malzeme ekle'),
      Wrap(
        spacing: 9,
        runSpacing: 10,
        children: [
          for (final f in b.foods.keys)
            if (f != 'Water' && !s.shopping.contains(f))
              choice(c, b.label(f), false, () {
                s.shopping.add(f);
                s.save();
              }),
        ],
      ),
    ]),
  );
}

void saveCard(BuildContext c, AppStore s, Recipe r) {
  String note = s.notes[r.id] ?? '', name = '';
  final selected = {
    for (final e in s.albums.entries)
      if (e.value.contains(r.id)) e.key,
  };
  sheet(
    c,
    StatefulBuilder(
      builder: (ctx, set) => Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(r.name, style: serif(29)),
          gap(18),
          TextFormField(
            initialValue: note,
            decoration: const InputDecoration(
              labelText: 'Tarif notum',
              hintText: 'Bir dahaki sefere…',
            ),
            minLines: 2,
            maxLines: 5,
            maxLength: 600,
            onChanged: (v) => note = v,
          ),
          heading('Koleksiyonlar'),
          Wrap(
            spacing: 8,
            runSpacing: 9,
            children: [
              for (final a in {...s.albums.keys, ...selected})
                choice(
                  ctx,
                  a,
                  selected.contains(a),
                  () => set(() {
                    if (!selected.add(a)) selected.remove(a);
                  }),
                ),
            ],
          ),
          gap(12),
          TextField(
            maxLength: 35,
            decoration: const InputDecoration(hintText: 'Yeni koleksiyon adı'),
            onChanged: (v) => name = v.trim(),
          ),
          gap(14),
          action(ctx, 'Deftere kaydet', () {
            if (note.trim().isEmpty) {
              s.notes.remove(r.id);
            } else {
              s.notes[r.id] = note.trim();
            }
            if (name.isNotEmpty) selected.add(name);
            for (final a in s.albums.values) {
              a.remove(r.id);
            }
            for (final a in selected) {
              (s.albums[a] ??= <String>{}).add(r.id);
            }
            s.albums.removeWhere((k, v) => v.isEmpty);
            s.save();
            Navigator.pop(ctx);
          }),
        ],
      ),
    ),
  );
}

class Notebook extends StatefulWidget {
  final Book b;
  final AppStore s;
  const Notebook(this.b, this.s, {super.key});
  @override
  State<Notebook> createState() => _NotebookState();
}

class _NotebookState extends State<Notebook> {
  DateTime date = DateTime.now();
  String? album;
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: widget.s,
    builder: (c, _) {
      final b = widget.b, s = widget.s;
      const months = [
        'Ocak',
        'Şubat',
        'Mart',
        'Nisan',
        'Mayıs',
        'Haziran',
        'Temmuz',
        'Ağustos',
        'Eylül',
        'Ekim',
        'Kasım',
        'Aralık',
      ];
      final start = DateTime(date.year, date.month),
          end = DateTime(date.year, date.month + 1, 0);
      String day(int n) => AppStore.day(DateTime(date.year, date.month, n));
      final active = s.albums.containsKey(album) ? album : null;
      final list = active != null
          ? s.albums[active]!
          : s.journal[AppStore.day(date)] ?? <String>{};
      return page('Mutfak defterim', [
        heading('Koleksiyonlar'),
        Wrap(
          spacing: 8,
          runSpacing: 9,
          children: [
            choice(
              c,
              'Takvim',
              active == null,
              () => setState(() => album = null),
            ),
            for (final a in s.albums.keys)
              choice(c, a, active == a, () => setState(() => album = a)),
          ],
        ),
        gap(18),
        if (active == null) ...[
          panel(
            Column(
              children: [
                Row(
                  children: [
                    circle(
                      CupertinoIcons.chevron_left,
                      'Önceki ay',
                      () => setState(
                        () => date = DateTime(date.year, date.month - 1),
                      ),
                    ),
                    Expanded(
                      child: Text(
                        '${months[date.month - 1]} ${date.year}',
                        style: serif(22),
                        textAlign: TextAlign.center,
                      ),
                    ),
                    circle(
                      CupertinoIcons.chevron_right,
                      'Sonraki ay',
                      () => setState(
                        () => date = DateTime(date.year, date.month + 1),
                      ),
                    ),
                  ],
                ),
                gap(8),
                Row(
                  children: [
                    for (final d in ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pa'])
                      Expanded(
                        child: Center(child: Text(d, style: body(12, muted))),
                      ),
                  ],
                ),
                gap(5),
                for (int w = 1 - start.weekday + 1; w <= end.day; w += 7)
                  Row(
                    children: [
                      for (int i = w; i < w + 7; i++)
                        Expanded(
                          child: i < 1 || i > end.day
                              ? gap(1)
                              : Semantics(
                                  selected: i == date.day,
                                  label:
                                      '$i ${months[date.month - 1]}, ${s.journal[day(i)]?.length ?? 0} tarif',
                                  child: Press(
                                    Container(
                                      height: 49,
                                      alignment: Alignment.center,
                                      decoration: BoxDecoration(
                                        color: i == date.day ? fill : null,
                                        borderRadius: rad(16),
                                      ),
                                      child: Column(
                                        mainAxisAlignment:
                                            MainAxisAlignment.center,
                                        children: [
                                          Text(
                                            '$i',
                                            style: body(
                                              14,
                                              i == date.day ? onFill : ink,
                                            ),
                                          ),
                                          if (s.journal[day(i)]?.isNotEmpty ??
                                              false)
                                            Container(
                                              width: 5,
                                              height: 5,
                                              decoration: BoxDecoration(
                                                shape: BoxShape.circle,
                                                color: i == date.day
                                                    ? onFill
                                                    : tone(c),
                                              ),
                                            ),
                                        ],
                                      ),
                                    ),
                                    () => setState(
                                      () => date = DateTime(
                                        date.year,
                                        date.month,
                                        i,
                                      ),
                                    ),
                                  ),
                                ),
                        ),
                    ],
                  ),
              ],
            ),
            pad: 10,
          ),
          heading('${date.day} ${months[date.month - 1]}'),
        ] else
          heading(active),
        if (list.isEmpty)
          Text(
            'Bu gün için kayıt yok. Tamamladığın tarifler burada görünür.',
            style: body(15, muted),
          ),
        for (final id in list) ...[
          rowRecipe(
            b.get(id),
            () => open(c, Detail(b, s, b.get(id), null)),
            s.notes[id] ?? b.get(id).category,
          ),
          gap(12),
        ],
        heading('Tarif notları'),
        if (s.notes.isEmpty)
          Text(
            'Tarif sayfasından not ekleyebilir ve koleksiyon oluşturabilirsin.',
            style: body(15, muted),
          ),
        for (final e in s.notes.entries) ...[
          rowRecipe(b.get(e.key), () => saveCard(c, s, b.get(e.key)), e.value),
          gap(12),
        ],
      ]);
    },
  );
}

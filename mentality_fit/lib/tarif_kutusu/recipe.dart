part of 'tarif_kutusu.dart';

class Detail extends StatelessWidget {
  final Book b;
  final AppStore s;
  final Recipe r;
  final String? tag;
  const Detail(this.b, this.s, this.r, this.tag, {super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: s,
    builder: (c, _) {
      final e = s.edit(r);
      final saved = s.favorites.contains(r.id);
      final tried = s.tried.contains(r.id);
      final session = s.sessions[r.id];
      return Scaffold(
        body: SafeArea(
          child: limit(
            scroll([
              Stack(
                children: [
                  AspectRatio(
                    aspectRatio: 1.19,
                    child: Press(
                      photo('food_${r.id}', radius: 31, tag: tag),
                      () => open(c, PhotoAlbum(r, 0)),
                      label: '${r.name} fotoğrafını büyüt',
                    ),
                  ),
                  Positioned(
                    left: 12,
                    bottom: 12,
                    child: glass(
                      c,
                      Press(
                        Container(
                          padding: const EdgeInsets.symmetric(horizontal: 15),
                          constraints: const BoxConstraints(minHeight: 48),
                          alignment: Alignment.center,
                          child: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(
                                CupertinoIcons.photo_on_rectangle,
                                size: 19,
                                color: ink,
                              ),
                              gap(8),
                              Text(
                                '${r.gallery.length} fotoğraf',
                                style: body(14),
                              ),
                            ],
                          ),
                        ),
                        () => open(c, PhotoAlbum(r, 0)),
                        label: 'Fotoğraf albümünü aç',
                      ),
                    ),
                  ),
                  Positioned(
                    right: 12,
                    bottom: 12,
                    child: glass(
                      c,
                      circle(
                        CupertinoIcons.info,
                        'Fotoğraf ve tarif kaynakları',
                        () => sources(c, r),
                        bg: Colors.transparent,
                      ),
                    ),
                  ),
                  Positioned(
                    left: 12,
                    top: 12,
                    child: glass(
                      c,
                      circle(
                        CupertinoIcons.chevron_back,
                        'Geri',
                        () => Navigator.pop(c),
                        bg: Colors.transparent,
                      ),
                    ),
                  ),
                ],
              ),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 6),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    gap(24),
                    Wrap(
                      spacing: 22,
                      runSpacing: 8,
                      children: [
                        meta(CupertinoIcons.clock, '${r.minutes} dk'),
                        meta(CupertinoIcons.person_2, '${e.servings} porsiyon'),
                      ],
                    ),
                    gap(12),
                    Text(r.name, style: serif(38)),
                    gap(8),
                    Text(
                      r.description,
                      style: body(16, muted, FontWeight.w400),
                    ),
                    gap(20),
                    Hero(
                      tag: 'cook-${r.id}',
                      child: Material(
                        type: MaterialType.transparency,
                        child: action(
                          c,
                          session == null
                              ? 'Pişirmeye başla'
                              : 'Pişirmeye devam et · Adım ${session['step'] + 1}',
                          () {
                            if (session == null) {
                              s.step(r, 0);
                            }
                            FocusManager.instance.primaryFocus?.unfocus();
                            Navigator.push<bool>(
                              c,
                              still(c)
                                  ? PageRouteBuilder<bool>(
                                      transitionDuration: Duration.zero,
                                      reverseTransitionDuration: Duration.zero,
                                      pageBuilder: (_, _, _) =>
                                          Cooking(b, s, r),
                                    )
                                  : CupertinoPageRoute<bool>(
                                      builder: (_) => Cooking(b, s, r),
                                    ),
                            ).then((done) {
                              if (done == true &&
                                  c.mounted &&
                                  tag != null &&
                                  tag!.startsWith('daily-')) {
                                Navigator.maybePop(c);
                              }
                            });
                          },
                          icon: CupertinoIcons.play_fill,
                        ),
                      ),
                    ),
                    gap(14),
                    Row(
                      children: [
                        Expanded(
                          child: action(
                            c,
                            'Favori',
                            () => feedback(c, s, () => s.favorite(r)),
                            icon: saved
                                ? CupertinoIcons.heart_fill
                                : CupertinoIcons.heart,
                            soft: true,
                          ),
                        ),
                        gap(12),
                        Expanded(
                          child: action(
                            c,
                            'Karşılaştır',
                            () => open(c, PairPage(b, s, r)),
                            icon: CupertinoIcons.chart_bar,
                            soft: true,
                          ),
                        ),
                      ],
                    ),
                    ateButton(c, b, s, r),
                    shareButton(c, b, s, r),
                    gap(12),
                    videoButton(c, r),
                    heading(
                      'Malzemeler',
                      end: TextButton(
                        onPressed: () => open(c, Editor(b, s, r)),
                        child: const Text('Tarifi düzenle'),
                      ),
                    ),
                    panel(
                      Column(
                        children: [
                          for (final i in r.ingredients) ...[
                            if (i != r.ingredients.first)
                              Divider(color: line, height: 1),
                            Padding(
                              padding: const EdgeInsets.symmetric(vertical: 15),
                              child: Row(
                                children: [
                                  Opacity(
                                    opacity: s.available.contains(i.food)
                                        ? 1
                                        : .42,
                                    child: glyph(i.food, color: tone(c)),
                                  ),
                                  gap(13),
                                  Expanded(
                                    child: Text(
                                      b.label(i.food),
                                      style: body(16),
                                    ),
                                  ),
                                  Text(
                                    '${e.amount(i)} g',
                                    style: body(15, muted),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                    gap(14),
                    action(
                      c,
                      'Eksikleri listeye ekle',
                      () {
                        s.addMissing(r);
                        open(c, Shopping(b, s));
                      },
                      icon: CupertinoIcons.cart,
                      soft: true,
                    ),
                    gap(10),
                    action(
                      c,
                      'Not ve koleksiyon',
                      () => saveCard(c, s, r),
                      icon: CupertinoIcons.bookmark,
                      soft: true,
                    ),
                    if (s.notes.containsKey(r.id)) ...[
                      gap(12),
                      panel(Text(s.notes[r.id]!, style: body(16))),
                    ],
                    if (r.ingredients.any((i) => swaps.containsKey(i.food)))
                      heading('Malzeme alternatifleri'),
                    for (final i in r.ingredients)
                      if (swaps.containsKey(i.food))
                        ExpansionTile(
                          tilePadding: EdgeInsets.zero,
                          title: Text(b.label(i.food), style: body(15)),
                          children: [
                            Padding(
                              padding: const EdgeInsets.only(bottom: 15),
                              child: Text(
                                swaps[i.food]!,
                                style: body(15, muted),
                              ),
                            ),
                          ],
                        ),
                    heading('Yapılış'),
                    panel(
                      Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          eyebrow('İLK KEZ YAPIYORSAN', tone(c)),
                          gap(9),
                          Text(r.tip, style: body(15)),
                        ],
                      ),
                      color: wash(MFColors.bright, .09),
                    ),
                    for (final (i, step) in r.steps.indexed) ...[
                      gap(26),
                      eyebrow('ADIM ${i + 1}', tone(c)),
                      gap(6),
                      Text(step.title, style: serif(26)),
                      gap(14),
                      for (final image in step.photos) guidePhoto(c, r, image),
                      moveList(c, step, 16),
                      cueCard(c, step, 15),
                      gap(12),
                    ],
                    if (!tried ||
                        !s.tasks.contains('cook-from-pantry') &&
                            r.missing(s.available).isEmpty)
                      action(
                        c,
                        tried
                            ? 'Elimdekilerle tekrar yaptım'
                            : 'Tarifi denedim',
                        () => feedback(
                          c,
                          s,
                          () => s.markTried(r),
                          message: 'Denenenlere eklendi',
                        ),
                        icon: CupertinoIcons.check_mark,
                      )
                    else
                      Center(
                        child: meta(
                          CupertinoIcons.check_mark_circled_solid,
                          'Denenmiş tarif',
                          tone(c),
                        ),
                      ),
                  ],
                ),
              ),
            ], side: 15),
          ),
        ),
      );
    },
  );
}

class PairPage extends StatefulWidget {
  final Book b;
  final AppStore s;
  final Recipe r;
  const PairPage(this.b, this.s, this.r, {super.key});
  @override
  State<PairPage> createState() => _PairPageState();
}

class _PairPageState extends State<PairPage> {
  late Recipe a = widget.r, z = widget.b.recipes.firstWhere((e) => e != a);
  @override
  Widget build(BuildContext c) => Scaffold(
    appBar: AppBar(title: const Text('Tarifler')),
    body: limit(
      Compare(
        widget.b,
        widget.s,
        a,
        z,
        (x, y) => setState(() {
          a = x;
          z = y;
        }),
      ),
    ),
  );
}

class Editor extends StatelessWidget {
  final Book b;
  final AppStore s;
  final Recipe r;
  const Editor(this.b, this.s, this.r, {super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: s,
    builder: (c, _) {
      final e = s.edit(r);
      final w = r.weight(e);
      final has = w != null && w > 0;
      return page('Tarifi düzenle', [
        Text(r.name, style: serif(33)),
        gap(9),
        Text(
          'Cetveli kaydır veya doğrudan girmek için sayıya dokun.',
          style: body(14, muted),
        ),
        gap(20),
        Quantity(
          label: 'Porsiyon',
          value: e.servings,
          min: 1,
          max: 24,
          step: 1,
          onChange: (n) => s.setEdit(r, RecipeEdit(n, e.grams)),
        ),
        gap(12),
        Text(
          'Porsiyon sayısı yemeği böler. Miktarları da değiştirmek için ölçekle.',
          style: body(14, muted),
        ),
        gap(17),
        action(
          c,
          'Malzemeleri ${e.servings} porsiyona ölçekle',
          () => feedback(
            c,
            s,
            () => s.setEdit(r, r.scaled(e.servings)),
            message: 'Malzemeler ölçeklendi',
          ),
        ),
        TextButton(
          onPressed: () => s.setEdit(r, RecipeEdit(r.servings)),
          child: const Text('Varsayılana dön'),
        ),
        heading('Malzeme miktarları'),
        for (final i in r.ingredients) ...[
          Quantity(
            label: b.label(i.food),
            value: e.amount(i),
            min: 0,
            max: 5000,
            step: 10,
            onChange: (n) =>
                s.setEdit(r, RecipeEdit(e.servings, {...e.grams, i.food: n})),
          ),
          gap(10),
        ],
        heading('Tahmini besin değerleri'),
        panel(
          Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              eyebrow('DEMO VERİSİ'),
              gap(15),
              Row(
                children: [
                  for (final name in ['Toplam', '1 porsiyon', if (has) '100 g'])
                    Expanded(child: Text(name, style: body(13, tone(c)))),
                ],
              ),
              for (var i = 0; i < 4; i++) ...[
                Divider(height: 28, color: line),
                Text(nutrientLabels[i], style: body(13, muted)),
                gap(5),
                Row(
                  children: [
                    for (final v in [
                      r.total(b, i, e),
                      r.basis(b, i, e, true),
                      if (has) r.basis(b, i, e, false),
                    ])
                      Expanded(
                        child: Text(
                          metric(v, i),
                          style: body(15, ink, FontWeight.w700),
                        ),
                      ),
                  ],
                ),
              ],
              if (has) ...[
                gap(20),
                Text(
                  'Tahmini pişmiş ağırlık · ${w.round()} g',
                  style: body(14, muted),
                ),
              ],
            ],
          ),
        ),
      ]);
    },
  );
}

class Quantity extends StatelessWidget {
  final String label;
  final int value, min, max, step;
  final ValueChanged<int> onChange;
  const Quantity({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.step,
    required this.onChange,
  });
  void edit(BuildContext c) {
    var input = '$value';
    sheet(
      c,
      StatefulBuilder(
        builder: (c, set) {
          final n = int.tryParse(input);
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(label, style: serif(30)),
              gap(15),
              TextFormField(
                autofocus: true,
                initialValue: input,
                keyboardType: TextInputType.number,
                inputFormatters: [
                  FilteringTextInputFormatter.digitsOnly,
                  LengthLimitingTextInputFormatter(4),
                ],
                onChanged: (v) => set(() => input = v),
                decoration: InputDecoration(
                  helperText: '$min–$max',
                  suffixText: step == 10 ? 'g' : null,
                ),
              ),
              gap(20),
              action(
                c,
                'Uygula',
                n == null || n < min || n > max
                    ? null
                    : () {
                        onChange(n);
                        Navigator.pop(c);
                      },
              ),
            ],
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext c) => panel(
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          runSpacing: 10,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 7),
              child: Text(label, style: body(15)),
            ),
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                circle(
                  CupertinoIcons.minus,
                  '$label azalt',
                  value > min
                      ? () => onChange((value - step).clamp(min, max))
                      : null,
                  bg: mist,
                  fg: tone(c),
                ),
                Flexible(
                  child: Press(
                    Container(
                      constraints: const BoxConstraints(
                        minWidth: 74,
                        minHeight: 48,
                      ),
                      alignment: Alignment.center,
                      width: 82,
                      child: AnimatedSwitcher(
                        duration: pace(c, 160),
                        child: Text(
                          '$value${step == 10 ? ' g' : ''}',
                          key: ValueKey(value),
                          style: body(15, ink, FontWeight.w700),
                        ),
                      ),
                    ),
                    () => edit(c),
                    label: '$label miktarını düzenle',
                  ),
                ),
                circle(
                  CupertinoIcons.plus,
                  '$label artır',
                  value < max
                      ? () => onChange((value + step).clamp(min, max))
                      : null,
                  bg: mist,
                  fg: tone(c),
                ),
              ],
            ),
          ],
        ),
        gap(4),
        _Ruler(this),
      ],
    ),
    pad: 11,
    radius: 22,
  );
}

class _Ruler extends StatefulWidget {
  final Quantity q;
  const _Ruler(this.q);
  @override
  State<_Ruler> createState() => _RulerState();
}

class _RulerState extends State<_Ruler> {
  double carry = 0;
  late int selected;
  static const stride = 14.0;
  void drag(DragUpdateDetails d) {
    final q = widget.q;
    carry -= d.delta.dx;
    final ticks = (carry / stride).truncate();
    if (ticks != 0) {
      final next = (selected + ticks * q.step).clamp(q.min, q.max);
      carry -= ticks * stride;
      if (next != selected) {
        selected = next;
        HapticFeedback.selectionClick();
        q.onChange(next);
      }
    }
    if ((selected == q.min && carry < 0) || (selected == q.max && carry > 0)) {
      carry = 0;
    }
    setState(() {});
  }

  void stop() => setState(() => carry = 0);
  @override
  Widget build(BuildContext c) {
    final q = widget.q;
    return GestureDetector(
      key: ValueKey('ruler-${q.label}'),
      excludeFromSemantics: true,
      behavior: HitTestBehavior.opaque,
      dragStartBehavior: DragStartBehavior.down,
      onHorizontalDragStart: (_) {
        selected = q.value;
        carry = 0;
      },
      onHorizontalDragUpdate: drag,
      onHorizontalDragEnd: (_) => stop(),
      onHorizontalDragCancel: stop,
      child: SizedBox(
        height: 48,
        child: CustomPaint(
          painter: _Graduations(q, still(c) ? 0 : carry, tone(c)),
        ),
      ),
    );
  }
}

class _Graduations extends CustomPainter {
  final Quantity q;
  final double carry;
  final Color tint;
  _Graduations(this.q, this.carry, this.tint);
  @override
  void paint(Canvas canvas, Size size) {
    final center = size.width / 2, pen = Paint()..strokeCap = StrokeCap.round;
    final half = (center / _RulerState.stride).ceil() + 1;
    for (int i = -half; i <= half; i++) {
      final x = center + i * _RulerState.stride - carry;
      final v = q.value + i * q.step;
      if (x < 3 || x > size.width - 3 || v < q.min || v > q.max) continue;
      final major = v % (q.step * 5) == 0;
      pen
        ..strokeWidth = major ? 2 : 1.4
        ..color = tint.withValues(
          alpha:
              (major ? .78 : .49) *
              math.min(1.0, (center - (x - center).abs()) / 26),
        );
      canvas.drawLine(Offset(x, major ? 14 : 21), Offset(x, 34), pen);
    }
    pen
      ..strokeWidth = 3
      ..color = tint;
    canvas.drawLine(Offset(center, 11), Offset(center, 36), pen);
  }

  @override
  bool shouldRepaint(_Graduations old) =>
      q.value != old.q.value || carry != old.carry || tint != old.tint;
}

void sources(BuildContext c, Recipe r) {
  final origin = r.origin;
  Widget link(String value) => Press(
    Padding(
      padding: const EdgeInsets.symmetric(vertical: 12),
      child: Row(
        children: [
          Expanded(child: Text(value, style: body(13, tone(c)))),
          gap(10),
          Icon(CupertinoIcons.doc_on_doc, size: 20, color: tone(c)),
        ],
      ),
    ),
    () async {
      await Clipboard.setData(ClipboardData(text: value));
      if (c.mounted) {
        HapticFeedback.selectionClick();
      }
    },
    label: 'Adresi kopyala',
  );
  sheet(
    c,
    Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text('Kaynaklar', style: serif(31)),
        gap(10),
        Text(
          'Adresi kopyalamak için bağlantıya dokun.',
          style: body(14, muted),
        ),
        Text(
          'Fotoğraflar farklı mutfaklardan örneklerdir. Malzeme ve miktarlar için tarifi izle. Görüntüler ekrana göre kırpılır.',
          style: body(14, muted),
        ),
        for (final entry in r.gallery)
          for (final credit in [entry.pic.credit]) ...[
            heading(entry.step == 0 ? 'Sunum' : 'Adım ${entry.step}'),
            Text(entry.pic.caption, style: body(14, muted)),
            Text(credit['title']!, style: body(16)),
            gap(5),
            Text(
              '${credit['artist']} · Wikimedia Commons',
              style: body(14, muted),
            ),
            link(credit['source']!),
            Text(credit['license']!, style: body(15)),
            link(credit['link']!),
          ],
        heading('Yapım videosu'),
        Text(r.video['title']!, style: body(15)),
        link(r.video['url']!),
        if (const {
          'musakka',
          'karniyarik',
          'menemen',
          'ekmek',
          'saksuka',
        }.contains(r.id)) ...[
          heading('Pişirme sıcaklığı'),
          link(
            'https://www.foodsafety.gov/food-safety-charts/safe-minimum-internal-temperatures',
          ),
        ],
        if (origin != null) ...[
          heading('Tarif'),
          Text(origin['title'], style: body(16)),
          gap(6),
          Text(
            'Wikibooks katkıda bulunanları · CC BY-SA 4.0',
            style: body(14, muted),
          ),
          link(origin['url']),
          Text(
            'Türkçeye uyarlandı. Ölçüler grama çevrildi, süreler ve pişirme adımları düzenlendi. Uyarlama aynı lisansla sunulur.',
            style: body(14, muted),
          ),
          link('https://creativecommons.org/licenses/by-sa/4.0/'),
        ],
      ],
    ),
  );
}

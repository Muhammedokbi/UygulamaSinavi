part of 'tarif_kutusu.dart';

class Compare extends StatefulWidget {
  final Book b;
  final AppStore s;
  final Recipe a, z;
  final void Function(Recipe, Recipe) pick;
  const Compare(this.b, this.s, this.a, this.z, this.pick, {super.key});
  @override
  State<Compare> createState() => _CompareState();
}

class _CompareState extends State<Compare> {
  bool portion = false;
  int nutrient = 0;
  Book get b => widget.b;
  Recipe get a => widget.a;
  Recipe get z => widget.z;
  void choose(bool left) {
    String q = '';
    sheet(
      context,
      StatefulBuilder(
        builder: (c, set) {
          final list = b.search(q, {});
          return Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                left ? 'İlk tarifi seç' : 'İkinci tarifi seç',
                style: serif(30),
              ),
              gap(17),
              TextField(
                decoration: const InputDecoration(
                  hintText: 'Tarif veya malzeme ara',
                  prefixIcon: Icon(CupertinoIcons.search),
                ),
                onChanged: (v) => set(() => q = v),
              ),
              gap(15),
              if (list.isEmpty)
                Text('Eşleşen tarif yok', style: body(16, muted)),
              for (final r in list) ...[
                Press(
                  panel(
                    Row(
                      children: [
                        photo(
                          'food_${r.id}',
                          width: 52,
                          height: 52,
                          radius: 14,
                        ),
                        gap(12),
                        Expanded(child: Text(r.name, style: body(15))),
                        if (r == (left ? a : z))
                          Icon(
                            CupertinoIcons.check_mark_circled_solid,
                            color: tone(c),
                          )
                        else if (r == (left ? z : a))
                          const Icon(CupertinoIcons.lock_fill, size: 18),
                      ],
                    ),
                    pad: 10,
                    radius: 18,
                  ),
                  r == (left ? z : a)
                      ? null
                      : () {
                          widget.pick(left ? r : a, left ? z : r);
                          Navigator.pop(c);
                        },
                ),
                gap(10),
              ],
            ],
          );
        },
      ),
    );
  }

  Widget balance(BuildContext c) {
    final n = nutrient;
    double? value(Recipe r) => r.basis(b, n, widget.s.edit(r), portion);
    final l = value(a), right = value(z);
    final tilt = l == null || right == null || l + right == 0
        ? 0.0
        : ((right - l) / (l + right) * 34).clamp(-15.0, 15.0);
    return Column(
      children: [
        LayoutBuilder(
          builder: (c, box) {
            final d = math.min(155.0, box.maxWidth * .38);
            return TweenAnimationBuilder<double>(
              tween: Tween(end: tilt),
              duration: pace(c, 510),
              curve: Curves.easeOutBack,
              builder: (c, v, _) => SizedBox(
                height: d + 51,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CustomPaint(painter: _Beam(v, tone(c))),
                    for (final (i, r) in [a, z].indexed)
                      Positioned(
                        top: 15 + (i == 0 ? -v : v),
                        left: box.maxWidth * (i == 0 ? .225 : .775) - d / 2,
                        child: Press(
                          Container(
                            width: d,
                            height: d,
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: snow,
                              boxShadow: shadow,
                            ),
                            child: AnimatedSwitcher(
                              duration: pace(c),
                              child: SizedBox.expand(
                                key: ValueKey(r.id),
                                child: photo('food_${r.id}', radius: 300),
                              ),
                            ),
                          ),
                          () => choose(i == 0),
                          label: '${r.name} tarifini değiştir',
                        ),
                      ),
                  ],
                ),
              ),
            );
          },
        ),
        gap(8),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (final (i, r) in [a, z].indexed)
              Expanded(
                child: Press(
                  Column(
                    children: [
                      Text(
                        r.name,
                        style: body(15),
                        textAlign: TextAlign.center,
                      ),
                      gap(5),
                      Text(
                        metric(value(r), n),
                        style: serif(25, color: tone(c)),
                      ),
                      gap(6),
                      Builder(
                        builder: (_) {
                          final e = widget.s.edit(r);
                          final w = r.weight(e);
                          return Text(
                            w == null || w <= 0
                                ? 'Gramaj bilinmiyor'
                                : 'Porsiyon ≈ ${(w / e.servings).round()} g',
                            style: body(12, muted),
                          );
                        },
                      ),
                      TextButton(
                        onPressed: () => choose(i == 0),
                        child: const Text('Değiştir'),
                      ),
                    ],
                  ),
                  () => choose(i == 0),
                ),
              ),
          ],
        ),
        if (l == null || right == null)
          Text(
            'Bu ölçü için karşılaştırma verisi eksik.',
            style: body(14, muted),
          ),
        gap(8),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          alignment: WrapAlignment.center,
          children: [
            for (int i = 0; i < 4; i++)
              choice(
                c,
                nutrientLabels[i],
                i == n,
                () => setState(() => nutrient = i),
              ),
          ],
        ),
        gap(9),
      ],
    );
  }

  Widget metricCard(int n) {
    final l = a.basis(b, n, widget.s.edit(a), portion),
        r = z.basis(b, n, widget.s.edit(z), portion);
    final m = (l ?? 0) > (r ?? 0) ? l : r;
    final factor = n == 0 ? 1 : 10;
    final diff = l == null || r == null
        ? null
        : ((l * factor).round() - (r * factor).round()) / factor;
    return panel(
      Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(nutrientLabels[n], style: body(15, muted)),
          gap(11),
          Row(
            children: [
              for (final (i, v) in [l, r].indexed) ...[
                if (i > 0) gap(22),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(metric(v, n), style: body(19, ink, FontWeight.w700)),
                      gap(9),
                      bar(
                        context,
                        m == null || m == 0 ? 0 : (v ?? 0) / m,
                        i == 0 ? tone(context) : const Color(0xff8897a7),
                      ),
                    ],
                  ),
                ),
              ],
            ],
          ),
          if (diff != null) ...[
            gap(14),
            Text(
              diff == 0
                  ? 'Gösterilen değerler eşit'
                  : '${diff > 0 ? a.name : z.name} · ${metric(diff.abs(), n)} daha fazla',
              style: body(13, muted),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext c) => scroll(
    [
      gap(10),
      Text('Tarif terazisi', style: serif(39)),
      gap(9),
      Text(
        'Tabağa dokunarak tarifi değiştir. Terazi, seçtiğin besin değeri daha yüksek olan tarafa eğilir.',
        style: body(14, muted),
      ),
      gap(22),
      balance(c),
      gap(15),
      action(
        c,
        'Tariflerin yerini değiştir',
        () {
          HapticFeedback.selectionClick();
          widget.pick(z, a);
        },
        icon: CupertinoIcons.arrow_right_arrow_left,
        soft: true,
      ),
      heading('Besin değerleri'),
      Text('Tahmini değerler · Demo verisi', style: body(13, muted)),
      gap(16),
      panel(
        Row(
          children: [
            for (final p in [false, true])
              Expanded(
                child: Press(
                  AnimatedContainer(
                    duration: pace(c, 180),
                    alignment: Alignment.center,
                    constraints: const BoxConstraints(minHeight: 48),
                    decoration: BoxDecoration(
                      color: p == portion ? tone(c) : snow,
                      borderRadius: rad(18),
                    ),
                    child: Text(
                      p ? '1 porsiyon' : '100 g',
                      style: body(15, p == portion ? snow : ink),
                    ),
                  ),
                  () => setState(() => portion = p),
                ),
              ),
          ],
        ),
        pad: 5,
      ),
      gap(20),
      Row(
        children: [
          Expanded(child: Text(a.name, style: body(14, tone(c)))),
          gap(14),
          Expanded(child: Text(z.name, style: body(14, muted))),
        ],
      ),
      gap(12),
      for (int n = 0; n < 4; n++) ...[metricCard(n), gap(13)],
    ],
    id: 'compare',
    bottom: 130,
  );
}

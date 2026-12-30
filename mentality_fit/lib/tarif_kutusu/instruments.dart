part of 'tarif_kutusu.dart';

class Tray extends StatelessWidget {
  final Book b;
  final AppStore s;
  const Tray(this.b, this.s, {super.key});
  @override
  Widget build(BuildContext c) {
    final foods = s.pantry.toList();
    void toggle(String f) => feedback(c, s, () => s.selectFood(f));
    Widget token(String f) => Container(
      width: 46,
      height: 46,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: snow,
        boxShadow: shadow,
      ),
      alignment: Alignment.center,
      child: glyph(f, size: 27, color: tone(c)),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        DragTarget<String>(
          onWillAcceptWithDetails: (d) => !s.pantry.contains(d.data),
          onAcceptWithDetails: (d) => toggle(d.data),
          builder: (c, candidates, _) {
            final hover = candidates.isNotEmpty;
            return AnimatedContainer(
              duration: pace(c),
              padding: const EdgeInsets.all(7),
              decoration: BoxDecoration(
                borderRadius: rad(34),
                border: Border.all(
                  color: hover ? tone(c) : const Color(0xffd30000),
                ),
                gradient: LinearGradient(
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                  colors: [snow, line, snow],
                ),
                boxShadow: shadow,
              ),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  vertical: 13,
                  horizontal: 10,
                ),
                decoration: BoxDecoration(
                  borderRadius: rad(28),
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [
                      wash(MFColors.bright, hover ? .29 : .18),
                      wash(MFColors.bright, .06),
                    ],
                  ),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(CupertinoIcons.tray, size: 16, color: tone(c)),
                        gap(8),
                        Flexible(
                          child: eyebrow(
                            'TEPSİ   /   ${foods.length} MALZEME',
                            tone(c),
                          ),
                        ),
                      ],
                    ),
                    gap(11),
                    AnimatedSize(
                      duration: pace(c),
                      curve: Curves.easeOutCubic,
                      child: Wrap(
                        spacing: 8,
                        runSpacing: 7,
                        alignment: WrapAlignment.center,
                        children: [
                          for (final (i, f) in foods.indexed)
                            TweenAnimationBuilder<double>(
                              key: ValueKey(f),
                              duration: pace(c, 340),
                              tween: Tween(begin: 0, end: 1),
                              curve: Curves.easeOutBack,
                              builder: (_, v, child) => Transform.translate(
                                offset: Offset(0, 20 * (1 - v)),
                                child: Transform.scale(scale: v, child: child),
                              ),
                              child: Press(
                                Transform.rotate(
                                  angle: (i.isEven ? 1 : -1) * .14,
                                  child: b.foods[f]['pantryOnly'] == true
                                      ? Container(
                                          constraints: const BoxConstraints(
                                            minWidth: 48,
                                            minHeight: 48,
                                          ),
                                          padding: const EdgeInsets.all(10),
                                          decoration: BoxDecoration(
                                            color: snow,
                                            borderRadius: rad(20),
                                          ),
                                          child: Text(
                                            b.label(f),
                                            style: body(13),
                                          ),
                                        )
                                      : token(f),
                                ),
                                () => toggle(f),
                                label: '${b.label(f)} çıkar',
                              ),
                            ),
                          for (int i = foods.length; i < 5; i++)
                            Container(
                              width: 46,
                              height: 46,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                border: Border.all(
                                  color: tone(c).withValues(alpha: .22),
                                ),
                              ),
                              child: Icon(
                                CupertinoIcons.plus,
                                size: 14,
                                color: tone(c).withValues(alpha: .55),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            );
          },
        ),
        if (s.spor case final spor?) ...[
          gap(18),
          action(
            c,
            'Buzdolabını kamerayla tara',
            () => spor.scanFridge(c),
            icon: CupertinoIcons.camera,
          ),
        ],
        gap(22),
        Fridge(b, s),
      ],
    );
  }
}

class _Beam extends CustomPainter {
  final double tilt;
  final Color color;
  _Beam(this.tilt, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final x = size.width / 2, y = size.height - 26;
    final p = Paint()
      ..color = color
      ..strokeCap = StrokeCap.round
      ..strokeWidth = 2;
    canvas.drawPath(
      Path()
        ..moveTo(x, y - 4)
        ..lineTo(x - 14, y + 23)
        ..lineTo(x + 14, y + 23)
        ..close(),
      p,
    );
    canvas.drawLine(Offset(x - 25, y + 23), Offset(x + 25, y + 23), p);
    canvas.drawLine(Offset(x * .45, y - tilt), Offset(x * 1.55, y + tilt), p);
    for (final sign in [-1, 1]) {
      final px = x + sign * x * .55, py = y + sign * tilt;
      canvas.drawLine(Offset(px, py), Offset(px, py - 8), p);
      canvas.drawLine(Offset(px - 25, py - 8), Offset(px + 25, py - 8), p);
    }
    canvas.drawCircle(Offset(x, y), 6, p);
    canvas.drawCircle(Offset(x, y), 2, p..color = snow);
  }

  @override
  bool shouldRepaint(_Beam old) => tilt != old.tilt || color != old.color;
}

/// Tabs are derived from the filtered catalogue so every visible letter works.
class IndexCards extends StatefulWidget {
  final List<Recipe> list;
  final void Function(Recipe, String) open;
  final AppStore store;
  const IndexCards(this.list, this.store, this.open, {super.key});
  @override
  State<IndexCards> createState() => _IndexCardsState();
}

class _IndexCardsState extends State<IndexCards> {
  String? selected;
  @override
  Widget build(BuildContext c) {
    final list = [...widget.list]
      ..sort((a, b) => fold(a.name).compareTo(fold(b.name)));
    final letters = list.map((r) => r.name[0]).toSet().toList();
    final active = letters.contains(selected) ? selected : null;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 7,
          runSpacing: 5,
          children: [
            for (final letter in ['A–Z', ...letters])
              Press(
                AnimatedContainer(
                  duration: pace(c, 180),
                  constraints: const BoxConstraints(
                    minHeight: 46,
                    minWidth: 46,
                  ),
                  alignment: Alignment.center,
                  width: letter == 'A–Z' ? 55 : 46,
                  decoration: BoxDecoration(
                    color: (active ?? 'A–Z') == letter
                        ? tone(c)
                        : wash(MFColors.bright, .11),
                    borderRadius: const BorderRadius.vertical(
                      top: Radius.circular(15),
                      bottom: Radius.circular(5),
                    ),
                  ),
                  child: Text(
                    letter,
                    style: body(
                      15,
                      (active ?? 'A–Z') == letter ? snow : tone(c),
                      FontWeight.w700,
                    ),
                  ),
                ),
                () =>
                    setState(() => selected = letter == 'A–Z' ? null : letter),
              ),
          ],
        ),
        gap(7),
        for (final (i, r) in list.indexed)
          if (active == null || r.name.startsWith(active)) ...[
            Press(
              panel(
                Row(
                  children: [
                    Column(
                      children: [
                        Text(
                          r.name[0],
                          style: serif(28, italic: true, color: tone(c)),
                        ),
                        gap(4),
                        Text('0${i + 1}', style: body(11, muted)),
                      ],
                    ),
                    gap(12),
                    Container(width: 1, color: line, height: 74),
                    gap(14),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(r.name, style: serif(23)),
                          gap(6),
                          Text(
                            '${r.minutes} dk  ·  ${widget.store.edit(r).servings} porsiyon',
                            style: body(13, muted),
                          ),
                          if (widget.store.favorites.contains(r.id))
                            meta(CupertinoIcons.heart_fill, 'Favori', tone(c)),
                        ],
                      ),
                    ),
                    gap(6),
                    Transform.rotate(
                      angle: i.isEven ? .045 : -.045,
                      child: photo(
                        'food_${r.id}',
                        width: 80,
                        height: 86,
                        radius: 15,
                        tag: 'index-${r.id}',
                      ),
                    ),
                  ],
                ),
                pad: 15,
                radius: 19,
              ),
              () => widget.open(r, 'index-${r.id}'),
            ),
            gap(12),
          ],
      ],
    );
  }
}

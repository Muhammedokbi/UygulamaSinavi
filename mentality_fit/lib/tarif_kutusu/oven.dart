part of 'tarif_kutusu.dart';

const enamel = [
  Color(0xffbdc5ce),
  Color(0xff53736a),
  Color(0xff875267),
  Color(0xff45546b),
  Color(0xffaa785d),
];

class Rewards extends StatelessWidget {
  final AppStore store;
  const Rewards(this.store, {super.key});
  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: store,
    builder: (c, _) {
      final s = store;
      return page('Ödüllerim', [
        Text('Fırın koleksiyonu', style: serif(31)),
        gap(8),
        Text(
          '${s.badges.length} rozetin var. Fırın kapağına dokunarak tepsiyi yakından görebilirsin.',
          style: body(15, muted),
        ),
        gap(15),
        Oven(
          clock: KitchenClock('Önizleme', 1200, 480, null),
          id: 'baklava-0',
          finish: s.ovenChoice,
          preview: true,
        ),
        gap(12),
        for (final (i, name) in ovenNames.indexed) ...[
          Press(
            panel(
              Row(
                children: [
                  Container(
                    width: 31,
                    height: 31,
                    decoration: BoxDecoration(
                      color: enamel[i],
                      shape: BoxShape.circle,
                    ),
                  ),
                  gap(13),
                  Expanded(child: Text(name, style: body(16))),
                  if (s.badges.length < ovenGoals[i]) ...[
                    Text('${ovenGoals[i]} rozet', style: body(13, muted)),
                    gap(6),
                    Icon(CupertinoIcons.lock, size: 16, color: muted),
                  ] else if (s.ovenChoice == i)
                    Icon(
                      CupertinoIcons.check_mark_circled_solid,
                      color: tone(c),
                    )
                  else
                    Text('Seç', style: body(15, tone(c))),
                ],
              ),
              pad: 15,
            ),
            () {
              if (s.badges.length < ovenGoals[i]) {
                ScaffoldMessenger.of(c)
                  ..clearSnackBars()
                  ..showSnackBar(
                    SnackBar(
                      content: Text(
                        'Bu renk için ${ovenGoals[i] - s.badges.length} rozet daha kazan.',
                      ),
                    ),
                  );
                return;
              }
              HapticFeedback.selectionClick();
              s.oven = i;
              s.save();
            },
            label: '$name fırın',
          ),
          gap(9),
        ],
        heading('Unvanlarım'),
        if (s.badges.isEmpty)
          Text('İlk unvanın için bir tarif favorile.', style: body(15, muted)),
        Wrap(
          spacing: 9,
          runSpacing: 9,
          children: [
            for (final (i, key) in badgeKeys.indexed)
              if (s.badges.contains(key))
                choice(c, titles[i], s.titleKey == key, () {
                  s.titleKey = s.titleKey == key ? '' : key;
                  s.save();
                }),
          ],
        ),
      ]);
    },
  );
}

class Oven extends StatefulWidget {
  final KitchenClock clock;
  final String id;
  final int finish;
  final bool preview;
  const Oven({
    super.key,
    required this.clock,
    required this.id,
    required this.finish,
    this.preview = false,
  });
  @override
  State<Oven> createState() => _OvenState();
}

class _OvenState extends State<Oven> with TickerProviderStateMixin {
  late final heat = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 4),
  );
  late final door = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 520),
  );
  bool openDoor = false;
  bool? wasDone;

  bool get active => widget.preview || widget.clock.running;
  void sync() {
    final reduce = still(context);
    final done = widget.clock.remaining == 0;
    if (wasDone == null && !widget.preview && active && !reduce && !done) {
      door.reverse(from: 1);
    } else if (wasDone != done && !widget.preview) {
      openDoor = done;
      if (!reduce) {
        if (done) {
          door.forward();
        } else {
          door.reverse();
        }
      }
    }
    wasDone = done;
    if (active && !reduce && TickerMode.valuesOf(context).enabled) {
      if (!heat.isAnimating) heat.repeat();
    } else {
      heat.stop();
    }
    if (reduce) {
      door.value = openDoor ? 1 : 0;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    sync();
  }

  @override
  void didUpdateWidget(Oven old) {
    super.didUpdateWidget(old);
    sync();
  }

  @override
  void dispose() {
    heat.dispose();
    door.dispose();
    super.dispose();
  }

  void toggle() {
    HapticFeedback.selectionClick();
    setState(() => openDoor = !openDoor);
    if (still(context)) {
      door.value = openDoor ? 1 : 0;
      return;
    }
    if (openDoor) {
      door.forward();
    } else {
      door.reverse();
    }
  }

  @override
  Widget build(BuildContext c) {
    final clock = widget.clock;
    final done = clock.remaining == 0;
    final fraction = (1 - clock.remaining / math.max(clock.total, 1)).clamp(
      0.0,
      1.0,
    );
    final recipe = widget.id.split('-').first;
    final asset = widget.id.contains('-') && recipe != 'extra'
        ? 'food_$recipe'
        : 'food_patates';
    return Semantics(
      button: true,
      label: openDoor ? 'Fırın kapağını kapat' : 'Fırın kapağını aç',
      value: 'Sürenin yüzde ${(100 * fraction).round()} kadarı geçti',
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: toggle,
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 390),
          child: RepaintBoundary(
            child: AspectRatio(
              aspectRatio: 340 / 209,
              child: FittedBox(
                child: SizedBox(
                  width: 340,
                  height: 209,
                  child: AnimatedBuilder(
                    animation: Listenable.merge([heat, door]),
                    child: ClipOval(
                      child: Image.asset(
                        'assets/tarif_kutusu/images/$asset.webp',
                        fit: BoxFit.cover,
                        width: 176,
                        height: 56,
                        excludeFromSemantics: true,
                        errorBuilder: (_, _, _) =>
                            photo('food_patates', height: 56),
                      ),
                    ),
                    builder: (c, child) {
                      final pull = Curves.easeInOutCubic.transform(door.value);
                      final scene = _OvenPaint(
                        heat.value,
                        pull,
                        fraction,
                        enamel[widget.finish],
                        active,
                        done,
                      );
                      return Stack(
                        children: [
                          Positioned.fill(child: CustomPaint(painter: scene)),
                          Positioned(
                            left: 54 - 9 * pull,
                            top: 80 + 16 * pull,
                            width: 176 + 18 * pull,
                            height: 56 + 4 * pull,
                            child: child!,
                          ),
                          Positioned.fill(
                            child: CustomPaint(painter: scene.front),
                          ),
                          Positioned(top: 143, right: 32, child: brand(21)),
                        ],
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _OvenPaint extends CustomPainter {
  final double time, pull, progress;
  final Color color;
  final bool hot, done, glass;
  _OvenPaint(
    this.time,
    this.pull,
    this.progress,
    this.color,
    this.hot,
    this.done, [
    this.glass = false,
  ]);
  _OvenPaint get front =>
      _OvenPaint(time, pull, progress, color, hot, done, true);
  @override
  bool shouldRepaint(_OvenPaint old) =>
      time != old.time ||
      pull != old.pull ||
      progress != old.progress ||
      color != old.color ||
      hot != old.hot ||
      done != old.done;
  @override
  void paint(Canvas c, Size s) {
    const black = Color(0xff10141a),
        silver = Color(0xffedf1f5),
        warm = Color(0xfff6b570);
    final phase = 2 * math.pi * time;
    Color blend(Color a, Color b, double f) => Color.lerp(a, b, f)!;
    void box(
      double x,
      double y,
      double w,
      double h,
      double r,
      Color shade, {
      List<Color>? shades,
    }) {
      final rect = Rect.fromLTWH(x, y, w, h);
      final brush = Paint()..color = shade;
      if (shades != null) {
        brush.shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: shades,
        ).createShader(rect);
      }
      c.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(r)), brush);
    }

    void line(double x, double y, double a, double b, Color col, double width) {
      c.drawLine(
        Offset(x, y),
        Offset(a, b),
        Paint()
          ..strokeWidth = width
          ..strokeCap = StrokeCap.round
          ..color = col,
      );
    }

    void ellipse(Rect rect, Color col) =>
        c.drawOval(rect, Paint()..color = col);
    if (!glass) {
      c.drawOval(
        Rect.fromLTWH(26, 174, 289, 15),
        Paint()
          ..color = const Color(0x55111a24)
          ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 7),
      );
      for (final x in [41.0, 267.0]) {
        box(x, 165, 30, 17, 6, black);
      }
      box(
        17,
        9,
        306,
        165,
        21,
        color,
        shades: [blend(color, silver, .56), color, blend(color, black, .45)],
      );
      box(
        17,
        14,
        306,
        160,
        18,
        color,
        shades: [blend(color, silver, .28), color, blend(color, black, .18)],
      );
      box(
        26,
        22,
        232,
        143,
        12,
        black,
        shades: [const Color(0xff454c54), black],
      );
      box(31, 26, 222, 134, 10, black);
      box(
        40,
        39,
        204,
        109,
        7,
        black,
        shades: [
          hot ? const Color(0xff5f301b) : black,
          black,
          hot ? const Color(0xff7f4224) : black,
        ],
      );
      if (hot) {
        final rect = Rect.fromLTWH(40, 39, 204, 109);
        c.drawRect(
          rect,
          Paint()
            ..shader = RadialGradient(
              center: const Alignment(0, -.65),
              radius: .85,
              colors: [
                warm.withValues(alpha: .42 + .05 * math.sin(phase)),
                Colors.transparent,
              ],
            ).createShader(rect),
        );
      }
      for (int j = 0; j < 3; j++) {
        final y = 53.0 + j * 5;
        line(
          60,
          y,
          226,
          y,
          hot
              ? warm.withValues(alpha: .7 + .17 * math.sin(phase + j))
              : const Color(0xff53535a),
          2,
        );
      }
      for (int i = 0; i < 3; i++) {
        final y = 82 + i * 18.0;
        line(42, y, 60, y - 6, const Color(0xff898a8d), 2);
        line(242, y, 224, y - 6, const Color(0xff898a8d), 2);
      }
      for (final (i, y) in [47.0, 87.0, 127.0].indexed) {
        final center = Offset(287, y);
        final rect = Rect.fromCircle(center: center, radius: 12);
        c.drawCircle(
          center + const Offset(1, 3),
          13,
          Paint()
            ..color = const Color(0x77090c12)
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 2),
        );
        c.drawCircle(center, 13, Paint()..color = black);
        c.drawCircle(
          center,
          11.8,
          Paint()
            ..shader = const SweepGradient(
              colors: [
                Color(0xff6d747e),
                silver,
                Color(0xff9099a5),
                silver,
                Color(0xff6d747e),
              ],
            ).createShader(rect),
        );
        for (int t = 0; t <= 10; t++) {
          final dir = Offset.fromDirection(math.pi * (.77 + t * .145));
          c.drawLine(
            center + dir * 15,
            center + dir * 16.6,
            Paint()
              ..color = black
              ..strokeWidth = 1.2,
          );
        }
        final pointer = Offset.fromDirection(
          -math.pi * .5 +
              (i == 0
                  ? progress * 2 * math.pi
                  : i == 1
                  ? 1.15
                  : -.96),
        );
        c.drawLine(
          center + pointer * 3,
          center + pointer * 10,
          Paint()
            ..color = black
            ..strokeWidth = 2,
        );
      }
      box(265, 37, 2, 115, 1, black.withValues(alpha: .26));
      return;
    }
    final y = 127 + 20 * pull;
    box(
      49 - 10 * pull,
      y,
      186 + 20 * pull,
      14,
      6,
      black,
      shades: [const Color(0xff595658), black],
    );
    box(45 - 10 * pull, y - 2, 194 + 20 * pull, 5, 2, const Color(0xff838284));
    if (hot) {
      c.save();
      c.clipRect(Rect.fromLTWH(41, 39, 204, 92 + 20 * pull));
      for (int i = 0; i < 8; i++) {
        final f = (time * (1 + i % 2) + i * .373) % 1;
        final pos = 68 + 20.0 * i + math.sin(phase + i) * 4;
        final bottom = 116.0 + 18 * pull - f * 58;
        final wave = math.sin(i + phase) * 9;
        final path = Path()
          ..moveTo(pos, bottom)
          ..cubicTo(
            pos + wave,
            bottom - 11,
            pos - wave,
            bottom - 19,
            pos + 5,
            bottom - 33,
          );
        c.drawPath(
          path,
          Paint()
            ..color = Colors.white.withValues(
              alpha: math.sin(f * math.pi) * .55,
            )
            ..style = PaintingStyle.stroke
            ..strokeWidth = 3.5
            ..maskFilter = const MaskFilter.blur(BlurStyle.normal, 3.5),
        );
      }
      c.restore();
    }
    final top = 27 + 146 * pull;
    final h = 129 - 104 * pull;
    box(
      30 - 7 * pull,
      top,
      224 + 14 * pull,
      h,
      8,
      black,
      shades: [
        const Color(0x54526b7c),
        const Color(0x10151d28),
        black.withValues(alpha: .28 + pull * .48),
      ],
    );
    final glint = Path()
      ..moveTo(56, top + 6)
      ..lineTo(102, top + 6)
      ..lineTo(160, top + h - 5)
      ..lineTo(119, top + h - 5)
      ..close();
    c.drawPath(glint, Paint()..color = Colors.white.withValues(alpha: .08));
    box(
      53,
      top + 5,
      178,
      10,
      5,
      black,
      shades: [silver, const Color(0xff8a939e), silver],
    );
    line(50, 155, 234, 155, const Color(0xff525861), 3);
    line(
      50,
      155,
      50 + 184 * progress,
      155,
      done ? const Color(0xffa5cdb9) : warm,
      3,
    );
    ellipse(
      const Rect.fromLTWH(302, 149, 6, 6),
      hot
          ? warm
          : done
          ? const Color(0xffb3d9be)
          : black,
    );
  }
}

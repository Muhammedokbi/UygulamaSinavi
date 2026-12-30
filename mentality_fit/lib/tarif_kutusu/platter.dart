part of 'tarif_kutusu.dart';

/// Horizontal travel advances a continuous dial. The photo, tick marks and
/// caption all read the same position, including while catching a spring.
class Platter extends StatefulWidget {
  final List<Recipe> recipes;
  final AppStore store;
  final int initial;
  final ValueChanged<int> change;
  final void Function(Recipe, String) show;
  const Platter(
    this.recipes,
    this.store,
    this.initial,
    this.change,
    this.show, {
    super.key,
  });
  @override
  State<Platter> createState() => _PlatterState();
}

class _PlatterState extends State<Platter> with TickerProviderStateMixin {
  late final AnimationController pos = AnimationController.unbounded(
    vsync: this,
    value: widget.initial.toDouble(),
  );
  late final raise = AnimationController.unbounded(vsync: this);
  double get lift => raise.value;
  void release(double velocity) {
    if (still(context)) {
      raise.value = 0;
      return;
    }
    raise.animateWith(
      SpringSimulation(
        SpringDescription.withDampingRatio(mass: 1, stiffness: 330, ratio: 1),
        lift,
        0,
        velocity,
      ),
    );
  }

  int get count => widget.recipes.length;
  int get current => pos.value.round() % count;
  @override
  void dispose() {
    raise.dispose();
    pos.dispose();
    super.dispose();
  }

  void snap(int target, [double? speed]) {
    final v = speed ?? pos.velocity;
    if (still(context)) {
      pos.value = target.toDouble();
    } else {
      pos.animateWith(
        SpringSimulation(
          SpringDescription.withDampingRatio(
            mass: 1,
            stiffness: 235,
            ratio: v.abs() > 1 ? .86 : 1,
          ),
          pos.value,
          target.toDouble(),
          v,
        ),
      );
    }
    widget.change(target % count);
    HapticFeedback.selectionClick();
  }

  void next() => snap(pos.value.round() + 1);
  void prev() => snap(pos.value.round() - 1);
  @override
  Widget build(BuildContext c) => LayoutBuilder(
    builder: (c, box) {
      final d = (box.maxWidth * .704).clamp(177.0, 340.0);
      final stride = d * 1.04;
      final reduced = still(c);
      return AnimatedBuilder(
        animation: Listenable.merge([pos, raise]),
        builder: (c, _) {
          final n = pos.value.round(),
              r = widget.recipes[current],
              s = widget.store;
          final saved = s.favorites.contains(r.id);
          final offset = reduced ? 0.0 : pos.value - n;
          return Column(
            children: [
              Row(
                children: [
                  gap(6),
                  Expanded(
                    child: eyebrow(
                      r.category.replaceAll('i', 'İ').toUpperCase(),
                      tone(c),
                    ),
                  ),
                  gap(8),
                  Text(
                    '${(current + 1).toString().padLeft(2, '0')}   /   $count',
                    style: body(12, muted).copyWith(
                      fontFeatures: [const FontFeature.tabularFigures()],
                    ),
                  ),
                  gap(7),
                ],
              ),
              gap(7),
              Semantics(
                label: 'Tarif çarkı',
                value: r.name,
                increasedValue: widget.recipes[(current + 1) % count].name,
                decreasedValue: widget.recipes[(current - 1) % count].name,
                onIncrease: next,
                onDecrease: prev,
                child: GestureDetector(
                  key: const ValueKey('platter'),
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragStart: (_) {
                    pos.stop();
                    raise.stop();
                  },
                  onVerticalDragUpdate: (e) =>
                      raise.value = (lift - e.delta.dy).clamp(0, 115),
                  onVerticalDragCancel: () => release(0),
                  onVerticalDragEnd: (e) {
                    final enter = lift - (e.primaryVelocity ?? 0) * .12 > 68;
                    release(
                      -(e.primaryVelocity ?? 0).clamp(-550, 550).toDouble(),
                    );
                    if (enter) {
                      HapticFeedback.lightImpact();
                      widget.show(r, 'daily-${r.id}');
                    }
                    if (pos.value != n) snap(n);
                  },
                  onHorizontalDragDown: (_) => pos.stop(),
                  onHorizontalDragCancel: () {
                    if (!pos.isAnimating && pos.value != pos.value.round()) {
                      snap(pos.value.round());
                    }
                  },
                  onHorizontalDragUpdate: (e) =>
                      pos.value -= e.delta.dx / stride,
                  onHorizontalDragEnd: (e) {
                    final v = -e.velocity.pixelsPerSecond.dx / stride;
                    snap((pos.value + (v * .16).clamp(-1.25, 1.25)).round(), v);
                  },
                  child: SizedBox(
                    height: d + 46,
                    width: double.infinity,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        CustomPaint(
                          size: Size.square(d + 42),
                          painter: _Dial(reduced ? 0 : pos.value, tone(c)),
                        ),
                        for (final k in [n - 1, n + 1, n])
                          Builder(
                            key: ValueKey(k),
                            builder: (c) {
                              final delta = k - pos.value;
                              final item = widget.recipes[k % count];
                              final tag = 'daily-${item.id}';
                              final scale = 1 - .2 * delta.abs().clamp(0, 1);
                              return Transform.translate(
                                offset: Offset(
                                  delta * stride,
                                  reduced || k != n ? 0 : -lift * .4,
                                ),
                                child: Transform.scale(
                                  scale:
                                      scale +
                                      (reduced || k != n ? 0 : lift * .0008),
                                  child: Transform.rotate(
                                    angle: reduced ? 0 : delta * .86,
                                    child: Press(
                                      Container(
                                        width: d,
                                        height: d,
                                        padding: const EdgeInsets.all(7),
                                        decoration: BoxDecoration(
                                          shape: BoxShape.circle,
                                          color: snow,
                                          border: Border.all(
                                            color: const Color(0xffd7dfeb),
                                          ),
                                          boxShadow: [
                                            BoxShadow(
                                              color: Color(0x412f4058),
                                              blurRadius: 19,
                                              offset: Offset(
                                                -delta * 8,
                                                11 + lift * .1,
                                              ),
                                            ),
                                            BoxShadow(
                                              color: _night
                                                  ? Colors.black26
                                                  : Colors.white,
                                              blurRadius: 14,
                                              offset: Offset(-3, -4),
                                            ),
                                          ],
                                        ),
                                        child: Depth(
                                          photo(
                                            'food_${item.id}',
                                            radius: 400,
                                            tag: tag,
                                          ),
                                          amount: .52,
                                        ),
                                      ),
                                      () => k == n
                                          ? widget.show(item, tag)
                                          : snap(k),
                                      label: k == n
                                          ? 'Tarifi aç'
                                          : k > n
                                          ? 'Sonraki tarif'
                                          : 'Önceki tarif',
                                    ),
                                  ),
                                ),
                              );
                            },
                          ),
                        Positioned(
                          top: 1,
                          child: Icon(
                            CupertinoIcons.arrowtriangle_down_fill,
                            color: tone(c),
                            size: 14,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
              gap(3),
              Row(
                children: [
                  glass(
                    c,
                    circle(
                      saved ? CupertinoIcons.heart_fill : CupertinoIcons.heart,
                      'Favori',
                      () => feedback(c, s, () => s.favorite(r)),
                      bg: Colors.transparent,
                      fg: tone(c),
                    ),
                  ),
                  gap(8),
                  Expanded(
                    child: Press(
                      Opacity(
                        opacity: 1 - offset.abs() * .78,
                        child: Transform.translate(
                          offset: Offset(-offset * 35, 0),
                          child: Column(
                            children: [
                              Text(
                                r.name,
                                textAlign: TextAlign.center,
                                style: serif(29),
                              ),
                              gap(7),
                              Wrap(
                                alignment: WrapAlignment.center,
                                spacing: 13,
                                runSpacing: 5,
                                children: [
                                  meta(CupertinoIcons.clock, '${r.minutes} dk'),
                                  meta(
                                    CupertinoIcons.person_2,
                                    '${s.edit(r).servings} porsiyon',
                                  ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ),
                      () => widget.show(r, 'daily-${r.id}'),
                    ),
                  ),
                  gap(8),
                  circle(
                    CupertinoIcons.arrow_up_right,
                    'Tarifi görüntüle',
                    () => widget.show(r, 'daily-${r.id}'),
                    bg: tone(c),
                    fg: snow,
                  ),
                ],
              ),
              gap(13),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  for (int i = 0; i < 7; i++)
                    Container(
                      width: i == current % 7 ? 16 : 5,
                      height: 5,
                      margin: const EdgeInsets.symmetric(horizontal: 3),
                      decoration: BoxDecoration(
                        color: i == current % 7
                            ? tone(c)
                            : const Color(0xffb7c1d0),
                        borderRadius: rad(6),
                      ),
                    ),
                ],
              ),
            ],
          );
        },
      );
    },
  );
}

class _Dial extends CustomPainter {
  final double angle;
  final Color color;
  _Dial(this.angle, this.color);
  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    canvas.translate(radius, radius);
    canvas.rotate(angle * math.pi / 3);
    final p = Paint()..strokeCap = StrokeCap.round;
    for (int i = 0; i < 120; i++) {
      p
        ..strokeWidth = i % 5 == 0 ? 1.6 : 1
        ..color = color.withValues(alpha: i % 5 == 0 ? .67 : .34);
      canvas.drawLine(
        Offset(0, radius - 11),
        Offset(0, radius - (i % 5 == 0 ? 4 : 8)),
        p,
      );
      canvas.rotate(math.pi / 60);
    }
  }

  @override
  bool shouldRepaint(_Dial old) => angle != old.angle || color != old.color;
}

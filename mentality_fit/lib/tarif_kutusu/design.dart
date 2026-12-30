part of 'tarif_kutusu.dart';

BorderRadius rad(double r) => BorderRadius.circular(r);
Widget gap(double n) => SizedBox(height: n, width: n);
TextStyle body([
  double size = 15,
  Color? color,
  FontWeight weight = FontWeight.w600,
]) => TextStyle(
  fontFamily: 'Manrope',
  fontWeight: weight,
  fontSize: size,
  color: color ?? ink,
  height: 1.4,
  letterSpacing: size > 16 ? -.45 : 0,
);
TextStyle serif(double size, {Color? color, bool italic = false}) => TextStyle(
  fontFamily: 'Newsreader',
  fontSize: size,
  fontWeight: FontWeight.w500,
  fontStyle: italic ? FontStyle.italic : FontStyle.normal,
  color: color ?? ink,
  letterSpacing: -size * .035,
  height: 1.1,
);
Color tone(BuildContext c) => Theme.of(c).colorScheme.primary;
Color wash(Color c, [double f = .22]) => Color.lerp(mist, c, f)!;
bool still(BuildContext c) =>
    MediaQuery.disableAnimationsOf(c) || MediaQuery.accessibleNavigationOf(c);
Duration pace(BuildContext c, [int ms = 240]) =>
    Duration(milliseconds: still(c) ? 0 : ms);
const bounce = BouncingScrollPhysics(parent: AlwaysScrollableScrollPhysics());
const shadow = [
  BoxShadow(color: Color(0x0d000000), blurRadius: 18, offset: Offset(0, 6)),
];
Widget glyph(String name, {Color? color, double size = 22}) => SvgPicture.asset(
  'assets/tarif_kutusu/images/glyph_$name.svg',
  width: size,
  height: size,
  colorFilter: ColorFilter.mode(color ?? ink, BlendMode.srcIn),
);
Widget sealArt(String name, [double size = 60]) => ColorFiltered(
  colorFilter: const ColorFilter.matrix([
    .28,
    .47,
    .07,
    0,
    8,
    .27,
    .49,
    .11,
    0,
    14,
    .28,
    .49,
    .18,
    0,
    21,
    0,
    0,
    0,
    1,
    0,
  ]),
  child: SvgPicture.asset(
    'assets/tarif_kutusu/images/seal_${name.toLowerCase()}.svg',
    width: size,
    height: size,
  ),
);
Widget photo(
  String asset, {
  double? height,
  double? width,
  double radius = 20,
  String? tag,
}) {
  final pic = ClipRRect(
    borderRadius: rad(radius),
    child: Image.asset(
      'assets/tarif_kutusu/images/$asset.webp',
      width: width ?? double.infinity,
      height: height,
      fit: BoxFit.cover,
      filterQuality: FilterQuality.medium,
      excludeFromSemantics: true,
    ),
  );
  return tag == null ? pic : Hero(tag: tag, child: pic);
}

Widget panel(
  Widget child, {
  double pad = 18,
  Color? color,
  double radius = 24,
}) => Container(
  padding: EdgeInsets.all(pad),
  decoration: BoxDecoration(
    color: color ?? snow,
    borderRadius: rad(radius),
    boxShadow: shadow,
  ),
  child: child,
);
Widget heading(String title, {Widget? end}) => Padding(
  padding: const EdgeInsets.only(top: 22, bottom: 14),
  child: Row(
    children: [
      Expanded(child: Text(title, style: serif(27))),
      ?end,
    ],
  ),
);
Widget eyebrow(String text, [Color? color]) => Text(
  text,
  style: body(11, color ?? muted, FontWeight.w700).copyWith(letterSpacing: 1.4),
);
Widget glass(BuildContext c, Widget child, {double radius = 34}) {
  final solid = MediaQuery.highContrastOf(c) || still(c);
  return DecoratedBox(
    decoration: BoxDecoration(
      borderRadius: rad(radius),
      boxShadow: const [
        BoxShadow(
          color: Color(0x23000000),
          blurRadius: 23,
          offset: Offset(0, 7),
        ),
      ],
    ),
    child: ClipRRect(
      borderRadius: rad(radius),
      child: BackdropFilter(
        enabled: !solid,
        filter: ImageFilter.blur(sigmaX: 19, sigmaY: 19),
        child: Container(
          decoration: BoxDecoration(
            color: solid ? snow : null,
            gradient: solid
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      snow.withValues(alpha: .95),
                      snow.withValues(alpha: .77),
                      snow.withValues(alpha: .9),
                    ],
                  ),
            borderRadius: rad(radius),
            border: Border.all(
              color: Colors.white.withValues(alpha: .18),
            ),
          ),
          child: child,
        ),
      ),
    ),
  );
}

class Press extends StatefulWidget {
  final Widget child;
  final VoidCallback? tap;
  final String? label;
  final double scale;
  const Press(this.child, this.tap, {super.key, this.label, this.scale = .965});
  @override
  State<Press> createState() => _PressState();
}

class _PressState extends State<Press> {
  bool down = false;
  void hold(bool v) {
    if (v != down && mounted) {
      setState(() => down = v);
    }
  }

  @override
  Widget build(BuildContext c) => Semantics(
    button: true,
    enabled: widget.tap != null,
    label: widget.label,
    child: Listener(
      onPointerDown: (_) => hold(true),
      onPointerUp: (_) => hold(false),
      onPointerCancel: (_) => hold(false),
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapCancel: () => hold(false),
        onTap: widget.tap,
        child: AnimatedScale(
          duration: pace(c, down ? 75 : 260),
          curve: down ? Curves.easeOut : Curves.easeOutCubic,
          scale: down ? widget.scale : 1,
          child: AnimatedOpacity(
            duration: pace(c, 90),
            opacity: widget.tap == null
                ? 0.42
                : down
                ? 0.76
                : 1,
            child: widget.child,
          ),
        ),
      ),
    ),
  );
}

Widget action(
  BuildContext c,
  String name,
  VoidCallback? tap, {
  IconData? icon,
  bool soft = false,
}) => Press(
  Container(
    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    constraints: const BoxConstraints(minHeight: 54),
    decoration: BoxDecoration(
      color: soft ? wash(MFColors.bright) : fill,
      borderRadius: rad(22),
    ),
    child: Row(
      mainAxisAlignment: MainAxisAlignment.center,
      children: [
        if (icon != null) ...[
          Icon(icon, size: 20, color: soft ? tone(c) : onFill),
          gap(9),
        ],
        Flexible(
          child: Text(
            name,
            textAlign: TextAlign.center,
            style: body(15, soft ? tone(c) : onFill, FontWeight.w700),
          ),
        ),
      ],
    ),
  ),
  tap,
);
Widget circle(
  IconData icon,
  String label,
  VoidCallback? tap, {
  Color? bg,
  Color? fg,
}) => Press(
  Container(
    width: 48,
    height: 48,
    alignment: Alignment.center,
    decoration: BoxDecoration(shape: BoxShape.circle, color: bg ?? snow),
    child: Icon(icon, color: fg ?? (bg == fill ? onFill : ink), size: 22),
  ),
  tap,
  label: label,
  scale: .89,
);
Widget choice(
  BuildContext c,
  String label,
  bool yes,
  VoidCallback tap, {
  Widget? leading,
}) => Semantics(
  selected: yes,
  child: Press(
    AnimatedContainer(
      duration: pace(c, 175),
      padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 12),
      constraints: const BoxConstraints(minHeight: 48),
      decoration: BoxDecoration(
        borderRadius: rad(18),
        color: yes ? fill : snow,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (leading != null) ...[leading, gap(9)],
          Flexible(child: Text(label, style: body(14, yes ? onFill : ink))),
        ],
      ),
    ),
    () {
      HapticFeedback.selectionClick();
      tap();
    },
  ),
);
Widget limit(Widget child) => Align(
  alignment: Alignment.topCenter,
  child: ConstrainedBox(
    constraints: const BoxConstraints(maxWidth: 680),
    child: child,
  ),
);
Widget scroll(
  List<Widget> items, {
  String? id,
  double bottom = 36,
  double side = 21,
}) => ListView(
  key: id == null ? null : PageStorageKey(id),
  physics: bounce,
  keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
  padding: EdgeInsets.fromLTRB(side, 12, side, bottom),
  children: items,
);
Widget page(String title, List<Widget> items, {Widget? dock}) => Scaffold(
  appBar: AppBar(title: Text(title), leading: const BackButton()),
  body: SafeArea(top: false, child: limit(scroll(items))),
  bottomNavigationBar: dock,
);
void open(BuildContext c, Widget child) {
  FocusManager.instance.primaryFocus?.unfocus();
  Navigator.push<dynamic>(
    c,
    still(c)
        ? PageRouteBuilder<dynamic>(
            transitionDuration: Duration.zero,
            reverseTransitionDuration: Duration.zero,
            pageBuilder: (_, _, _) => child,
          )
        : CupertinoPageRoute<dynamic>(builder: (_) => child),
  );
}

void feedback(BuildContext c, AppStore s, VoidCallback fn, {String? message}) {
  final before = s.badges.toSet();
  fn();
  final diff = s.badges.difference(before);
  final unlocked = ovenGoals.where(
    (n) => before.length < n && s.badges.length >= n,
  );
  HapticFeedback.selectionClick();
  if (diff.isNotEmpty) {
    message =
        'Rozet kazandın · ${diff.map((k) => badgeTitles[badgeKeys.indexOf(k)]).join(', ')}';
  }
  if (unlocked.isNotEmpty) {
    message =
        '$message · ${ovenNames[ovenGoals.indexOf(unlocked.last)]} fırın açıldı';
  }
  if (message != null) {
    ScaffoldMessenger.of(c)
      ..clearSnackBars()
      ..showSnackBar(
        SnackBar(
          content: Text(message),
          duration: Duration(milliseconds: diff.isEmpty ? 1600 : 3200),
          behavior: SnackBarBehavior.floating,
          shape: RoundedRectangleBorder(borderRadius: rad(22)),
        ),
      );
  }
}

Future<void> sheet(BuildContext context, Widget content) =>
    showGeneralDialog<void>(
      context: context,
      barrierDismissible: true,
      barrierLabel: 'Kapat',
      useRootNavigator: false,
      barrierColor: Colors.transparent,
      transitionDuration: Duration.zero,
      pageBuilder: (c, _, _) => _Sheet(content),
    );

class _Sheet extends StatefulWidget {
  final Widget child;
  const _Sheet(this.child);
  @override
  State<_Sheet> createState() => _SheetState();
}

class _SheetState extends State<_Sheet> with SingleTickerProviderStateMixin {
  late final y = AnimationController.unbounded(vsync: this, value: 1);
  final key = GlobalKey();
  double get height => key.currentContext?.size?.height ?? 500;
  bool started = false;
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!started) {
      started = true;
      settle(false);
    }
  }

  void settle(bool close, [double velocity = 0]) {
    final target = close ? 1.0 : 0.0;
    if (still(context)) {
      y.value = target;
      if (close) {
        Navigator.pop(context);
      }
      return;
    }
    y
        .animateWith(
          SpringSimulation(
            SpringDescription.withDampingRatio(
              mass: 1,
              stiffness: 375,
              ratio: velocity.abs() > .5 ? 0.89 : 1,
            ),
            y.value,
            target,
            velocity,
          ),
        )
        .whenComplete(() {
          if (close && mounted && ModalRoute.of(context)!.isCurrent) {
            Navigator.pop(context);
          }
        });
  }

  @override
  void dispose() {
    y.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => AnimatedBuilder(
    animation: y,
    builder: (c, child) => Stack(
      children: [
        Positioned.fill(
          child: GestureDetector(
            onTap: () => settle(true),
            child: ColoredBox(
              color: Colors.black.withValues(
                alpha: .34 * (1 - y.value).clamp(0, 1),
              ),
            ),
          ),
        ),
        Align(
          alignment: Alignment.bottomCenter,
          child: FractionalTranslation(
            translation: Offset(0, y.value),
            child: child,
          ),
        ),
      ],
    ),
    child: Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(c).bottom),
      child: ConstrainedBox(
        key: key,
        constraints: BoxConstraints(
          maxWidth: 640,
          maxHeight: MediaQuery.sizeOf(c).height * .86,
        ),
        child: Material(
          color: mist,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(34)),
          clipBehavior: Clip.antiAlias,
          child: SafeArea(
            top: false,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onVerticalDragDown: (_) => y.stop(),
                  onVerticalDragCancel: () => settle(false),
                  onVerticalDragUpdate: (d) {
                    final v = y.value + d.delta.dy / height;
                    y.value = v < 0 ? v * .35 : v;
                  },
                  onVerticalDragEnd: (d) {
                    final v = d.velocity.pixelsPerSecond.dy / height;
                    settle(y.value + v * .19 > .42, v);
                  },
                  child: SizedBox(
                    height: 48,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Container(
                          width: 42,
                          height: 5,
                          decoration: BoxDecoration(
                            color: line,
                            borderRadius: rad(5),
                          ),
                        ),
                        Align(
                          alignment: Alignment.centerRight,
                          child: IconButton(
                            tooltip: 'Kapat',
                            onPressed: () => settle(true),
                            icon: Icon(
                              CupertinoIcons.xmark_circle_fill,
                              color: muted,
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                Flexible(
                  child: SingleChildScrollView(
                    physics: bounce,
                    padding: const EdgeInsets.fromLTRB(22, 0, 22, 24),
                    child: widget.child,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    ),
  );
}

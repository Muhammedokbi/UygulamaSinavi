part of 'tarif_kutusu.dart';

class DeviceInput {
  static const bridge = MethodChannel('tarifkutusu/screen');
  static final tilt = ValueNotifier(Offset.zero);
  static VoidCallback? shake;
  static void Function(String)? voice, stopped;
  /// Sekme görünür değilken sensörleri, mikrofonu ve ekranı açık tutmayı bırakır.
  static void setActive(bool active) {
    bridge.invokeMethod<void>('active', active).catchError((_) {});
    if (!active) stopped?.call('Sesli mod durduruldu');
  }

  static void install() {
    bridge.setMethodCallHandler((call) async {
      switch (call.method) {
        case 'tilt':
          final a = call.arguments as List;
          final next = Offset(
            (a[0] as num).toDouble().clamp(-6, 6),
            (a[1] as num).toDouble().clamp(-6, 6),
          );
          if ((next - tilt.value).distance > .12) tilt.value = next;
        case 'shuffle':
          shake?.call();
        case 'voice':
          voice?.call(call.arguments as String);
        case 'stopped':
          stopped?.call(call.arguments as String);
      }
    });
  }
}

class Depth extends StatelessWidget {
  final Widget child;
  final double amount;
  const Depth(this.child, {this.amount = 1, super.key});
  @override
  Widget build(BuildContext c) {
    if (still(c)) return child;
    return ValueListenableBuilder(
      valueListenable: DeviceInput.tilt,
      child: child,
      builder: (c, v, x) => Transform.translate(offset: v * amount, child: x),
    );
  }
}

String mealFor(int h) => h < 5
    ? 'Gece seçkisi'
    : h < 11
    ? 'Kahvaltı'
    : h < 15
    ? 'Öğle sofrası'
    : h < 18
    ? 'Çay saati'
    : 'Akşam sofrası';
List<Recipe> menuFor(Book b, AppStore s, int hour) {
  final priority = hour < 5
      ? ['Çorba', 'Meze']
      : hour < 11
      ? ['Kahvaltı']
      : hour < 15
      ? ['Makarna', 'Salata', 'Pilav']
      : hour < 18
      ? ['Tatlı']
      : ['Ana yemek', 'Yan yemek'];
  int score(Recipe r) =>
      (s.recommends(r) ? 0 : 100) +
      (s.favorites.contains(r.id) ? -14 : 0) +
      (s.tastes.isEmpty || s.tastes.contains(r.category) ? 0 : 25) +
      (priority.contains(r.category) ? 0 : 10) +
      (s.sessions.containsKey(r.id) ? -2 : 0);
  return [...b.recipes]..sort((a, z) {
    final d = score(a) - score(z);
    return d == 0 ? b.recipes.indexOf(a) - b.recipes.indexOf(z) : d;
  });
}

class PageAlbum extends StatefulWidget {
  final List<Recipe> list;
  final AppStore s;
  final void Function(Recipe, String) open;
  const PageAlbum(this.list, this.s, this.open, {super.key});
  @override
  State<PageAlbum> createState() => _PageAlbumState();
}

class _PageAlbumState extends State<PageAlbum> {
  final pages = PageController();
  int n = 0;
  @override
  void dispose() {
    pages.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) {
    void turn(int i) {
      if (still(c)) {
        pages.jumpToPage(i);
      } else {
        pages.animateToPage(
          i,
          duration: pace(c, 420),
          curve: Curves.easeOutCubic,
        );
      }
    }

    return Column(
      children: [
        Row(
          children: [
            circle(
              CupertinoIcons.chevron_left,
              'Önceki sayfa',
              n > 0 ? () => turn(n - 1) : null,
            ),
            Expanded(
              child: Center(
                child: eyebrow('${n + 1}   /   ${widget.list.length}'),
              ),
            ),
            circle(
              CupertinoIcons.chevron_right,
              'Sonraki sayfa',
              n + 1 < widget.list.length ? () => turn(n + 1) : null,
            ),
          ],
        ),
        gap(9),
        SizedBox(
          height: MediaQuery.textScalerOf(c).scale(16) > 20 ? 525 : 412,
          child: PageView.builder(
            controller: pages,
            onPageChanged: (i) => setState(() => n = i),
            itemCount: widget.list.length,
            itemBuilder: (c, i) {
              final r = widget.list[i], tag = 'page-${r.id}';
              return AnimatedBuilder(
                animation: pages,
                builder: (c, x) {
                  final f =
                      still(c) ||
                          !pages.hasClients ||
                          !pages.position.hasContentDimensions
                      ? 0.0
                      : ((pages.page ?? 0) - i).clamp(-1.0, 1.0);
                  return Transform(
                    alignment: f > 0
                        ? Alignment.centerRight
                        : Alignment.centerLeft,
                    transform: Matrix4.identity()
                      ..setEntry(3, 2, .0012)
                      ..rotateY(f * 1.12),
                    child: x,
                  );
                },
                child: Container(
                  margin: const EdgeInsets.only(left: 4, right: 4, bottom: 12),
                  padding: const EdgeInsets.fromLTRB(19, 13, 13, 11),
                  decoration: BoxDecoration(
                    borderRadius: const BorderRadius.horizontal(
                      left: Radius.circular(7),
                      right: Radius.circular(24),
                    ),
                    gradient: LinearGradient(
                      stops: const [0, .022, .056, 1],
                      colors: [line, wash(MFColors.bright, .18), snow, snow],
                    ),
                    boxShadow: shadow,
                  ),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: Press(
                          photo('food_${r.id}', radius: 16, tag: tag),
                          () => widget.open(r, tag),
                        ),
                      ),
                      gap(9),
                      Row(
                        children: [
                          Expanded(
                            child: Text(
                              '${r.category}    ·    ${r.minutes} dk',
                              style: body(14, muted),
                            ),
                          ),
                          circle(
                            widget.s.favorites.contains(r.id)
                                ? CupertinoIcons.bookmark_fill
                                : CupertinoIcons.bookmark,
                            'Sayfa ayracı',
                            () => feedback(
                              c,
                              widget.s,
                              () => widget.s.favorite(r),
                            ),
                            fg: tone(c),
                          ),
                        ],
                      ),
                      Press(
                        Text(
                          r.name,
                          style: serif(28),
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                        ),
                        () => widget.open(r, tag),
                      ),
                      Row(
                        children: [
                          Expanded(
                            child: TextButton(
                              onPressed: () => saveCard(c, widget.s, r),
                              child: const Text('Not al'),
                            ),
                          ),
                          Expanded(
                            child: TextButton(
                              onPressed: () => widget.open(r, tag),
                              child: const Text('Tarifi aç'),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
      ],
    );
  }
}

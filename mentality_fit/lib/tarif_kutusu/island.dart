part of 'tarif_kutusu.dart';

class Island extends StatefulWidget {
  final Widget child;
  final KitchenClocks clocks;
  final AppStore? store;
  const Island(this.child, this.clocks, {this.store, super.key});
  @override
  State<Island> createState() => _IslandState();
}

class _IslandState extends State<Island> with WidgetsBindingObserver {
  bool expanded = false;
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) widget.clocks.refresh();
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: widget.clocks,
    child: widget.child,
    builder: (c, child) {
      final bank = widget.clocks;
      final entries = bank.entries.entries.toList()
        ..sort((a, b) => a.value.remaining.compareTo(b.value.remaining));
      final show = entries.isNotEmpty && MediaQuery.viewInsetsOf(c).bottom == 0;
      final media = MediaQuery.of(c);
      final top = media.padding.top;
      return Stack(
        fit: StackFit.expand,
        children: [
          MediaQuery(
            data: media.copyWith(
              padding: media.padding.copyWith(top: top + (show ? 54 : 0)),
            ),
            child: child!,
          ),
          if (show && expanded)
            GestureDetector(
              onTap: () => setState(() => expanded = false),
              child: const ColoredBox(color: Colors.black38),
            ),
          if (show)
            Positioned(
              top: top + 3,
              left: 14,
              right: 14,
              child: Center(
                child: Material(
                  type: MaterialType.transparency,
                  child: AnimatedContainer(
                    duration: pace(c, 280),
                    curve: Curves.easeOutCubic,
                    width: expanded ? 460 : 214,
                    decoration: BoxDecoration(
                      color: const Color(0xff151b25),
                      borderRadius: rad(28),
                      boxShadow: shadow,
                      border: Border.all(color: Colors.white24),
                    ),
                    child: AnimatedSize(
                      duration: pace(c),
                      alignment: Alignment.topCenter,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Press(
                            Container(
                              height: 48,
                              padding: const EdgeInsets.symmetric(
                                horizontal: 15,
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    entries.first.value.running
                                        ? CupertinoIcons.timer
                                        : entries.first.value.remaining == 0
                                        ? CupertinoIcons.bell_fill
                                        : CupertinoIcons.pause_fill,
                                    color: Colors.white,
                                    size: 19,
                                  ),
                                  gap(10),
                                  Expanded(
                                    child: FittedBox(
                                      fit: BoxFit.scaleDown,
                                      alignment: Alignment.centerLeft,
                                      child: Text(
                                        expanded
                                            ? 'Mutfak adası'
                                            : entries.first.value.remaining == 0
                                            ? 'Süre doldu'
                                            : entries.first.value.text,
                                        style: body(17, Colors.white),
                                      ),
                                    ),
                                  ),
                                  Text(
                                    '× ${entries.length}',
                                    style: body(13, Colors.white70),
                                  ),
                                  gap(9),
                                  Icon(
                                    expanded
                                        ? CupertinoIcons.chevron_up
                                        : CupertinoIcons.chevron_down,
                                    color: Colors.white,
                                    size: 16,
                                  ),
                                ],
                              ),
                            ),
                            () => setState(() => expanded = !expanded),
                            label: 'Zamanlayıcılar',
                          ),
                          if (expanded)
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                maxHeight: media.size.height * .52,
                              ),
                              child: SingleChildScrollView(
                                padding: const EdgeInsets.fromLTRB(
                                  16,
                                  0,
                                  16,
                                  14,
                                ),
                                child: Column(
                                  children: [
                                    for (final e in entries) ...[
                                      const Divider(color: Colors.white24),
                                      if (e == entries.first || e.value.running)
                                        Oven(
                                          key: ValueKey(e.key),
                                          clock: e.value,
                                          id: e.key,
                                          finish: widget.store?.ovenChoice ?? 0,
                                        ),

                                      Align(
                                        alignment: Alignment.centerLeft,
                                        child: Text(
                                          e.value.label,
                                          style: body(14, Colors.white70),
                                        ),
                                      ),
                                      Row(
                                        children: [
                                          Expanded(
                                            child: FittedBox(
                                              fit: BoxFit.scaleDown,
                                              alignment: Alignment.centerLeft,
                                              child: Text(
                                                e.value.text,
                                                style: body(23, Colors.white),
                                              ),
                                            ),
                                          ),
                                          circle(
                                            CupertinoIcons.plus,
                                            'Bir dakika ekle',
                                            () =>
                                                bank.adjust(e.key, e.value, 60),
                                            bg: Colors.transparent,
                                            fg: Colors.white,
                                          ),
                                          circle(
                                            e.value.running
                                                ? CupertinoIcons.pause_fill
                                                : CupertinoIcons.play_fill,
                                            e.value.running
                                                ? 'Duraklat'
                                                : 'Başlat',
                                            () => bank.toggle(e.key, e.value),
                                            bg: Colors.transparent,
                                            fg: Colors.white,
                                          ),
                                          circle(
                                            CupertinoIcons.xmark_circle,
                                            'Sayacı kapat',
                                            () {
                                              if (entries.length == 1) {
                                                expanded = false;
                                              }
                                              bank.remove(e.key);
                                            },
                                            bg: Colors.transparent,
                                            fg: Colors.white,
                                          ),
                                        ],
                                      ),
                                    ],
                                    TextButton(
                                      onPressed: () {
                                        final id =
                                            'extra-${DateTime.now().microsecondsSinceEpoch}';
                                        bank.toggle(
                                          id,
                                          bank.get(id, 'Ek zamanlayıcı', 5),
                                        );
                                      },
                                      child: Text(
                                        '+ 5 dakikalık sayaç',
                                        style: body(15, Colors.white),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
        ],
      );
    },
  );
}

part of 'tarif_kutusu.dart';

class Cooking extends StatefulWidget {
  final Book b;
  final AppStore s;
  final Recipe r;
  const Cooking(this.b, this.s, this.r, {super.key});
  @override
  State<Cooking> createState() => _CookingState();
}

class _CookingState extends State<Cooking> {
  static const channel = MethodChannel('tarifkutusu/screen');
  Recipe get r => widget.r;
  AppStore get s => widget.s;
  late int step = ((s.sessions[r.id]?['step'] as int?) ?? 0).clamp(
    0,
    r.steps.length - 1,
  );
  late PageController pager = PageController(initialPage: step);
  final checked = <String>{};
  bool cinematic = false, listening = false;
  void stopVoice() {
    if (listening) {
      channel.invokeMethod<void>('listen', false).catchError((_) {});
    }
    listening = false;
    DeviceInput.voice = null;
    DeviceInput.stopped = null;
  }

  void notify(String text) {
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(content: Text(text)));
  }

  Future<void> startVoice() async {
    if (listening) {
      setState(stopVoice);
      return;
    }
    sheet(
      context,
      Builder(
        builder: (ctx) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Sesli pişirme', style: serif(30)),
            gap(13),
            Text(
              '“İleri”, “geri”, “süreyi başlat”, “duraklat” veya “dinlemeyi kapat” de.',
              style: body(17),
            ),
            gap(12),
            Text(
              'Android konuşma tanıma hizmeti mikrofonu kullanır. Çevrimdışı tanıma tercih edilir. Hizmet sesini sunucuda işleyebilir. Uzun sessizlikte dinleme kapanır.',
              style: body(14, muted),
            ),
            gap(16),
            action(ctx, 'Dinlemeyi başlat', () async {
              Navigator.pop(ctx);
              setState(() => listening = true);
              DeviceInput.voice = command;
              DeviceInput.stopped = (msg) {
                if (mounted) {
                  setState(stopVoice);
                  notify(msg);
                }
              };
              try {
                await channel.invokeMethod<void>('listen', true);
              } catch (_) {
                if (mounted) {
                  setState(stopVoice);
                  notify('Bu cihazda sesli mod kullanılamıyor.');
                }
              }
            }, icon: CupertinoIcons.mic),
          ],
        ),
      ),
    );
  }

  void command(String raw) {
    if (!mounted || !listening || ModalRoute.of(context)?.isCurrent != true) {
      return;
    }
    final text = fold(raw).replaceAll(RegExp('[^a-z ]'), '').trim();
    if (text == 'dinlemeyi kapat' || text == 'kapat') {
      setState(stopVoice);
      return;
    }
    if (text == 'ileri' || text.startsWith('sonraki')) {
      if (step + 1 < r.steps.length) {
        turn(step + 1);
      } else {
        notify('Son adımdasın.');
      }
      return;
    }
    if (text == 'geri' || text.startsWith('onceki')) {
      if (step > 0) turn(step - 1);
      return;
    }
    final item = r.steps[step], id = '${r.id}-$step';
    if (text.contains('baslat') ||
        text.contains('duraklat') ||
        text == 'durdur') {
      final clock = s.clocks.get(
        id,
        '${r.name} · ${item.title}',
        item.minutes ?? 5,
      );
      if (clock.running != text.contains('baslat')) s.clocks.toggle(id, clock);
      return;
    }
    notify('“İleri” veya “geri” demeyi dene.');
  }

  void finish() {
    stopVoice();
    final logged = logPortion(widget.b, s, r);
    feedback(
      context,
      s,
      () => s.finish(r),
      message: logged
          ? 'Tarif tamamlandı, 1 porsiyon güne eklendi'
          : 'Tarif tamamlandı',
    );
    Navigator.pop(context, true);
  }

  Widget immersive(BuildContext c, StepData cur, bool last) {
    final id = '${r.id}-$step';
    return Scaffold(
      backgroundColor: const Color(0xff1a100a),
      body: Stack(
        fit: StackFit.expand,
        children: [
          GestureDetector(
            onHorizontalDragEnd: (d) {
              final v = d.primaryVelocity ?? 0;
              if (v.abs() > 90) {
                turn((step + (v < 0 ? 1 : -1)).clamp(0, r.steps.length - 1));
              }
            },
            child: AnimatedSwitcher(
              duration: pace(c, 340),
              layoutBuilder: (x, old) =>
                  Stack(fit: StackFit.expand, children: [...old, ?x]),
              child: KeyedSubtree(
                key: ValueKey(step),
                child: photo(cur.photo, radius: 0),
              ),
            ),
          ),
          const IgnorePointer(
            child: DecoratedBox(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  stops: [0, .32, .62, 1],
                  colors: [
                    Color(0xaf1a0e06),
                    Color(0x181a0e06),
                    Color(0xe81a0e06),
                    Color(0xff140a05),
                  ],
                ),
              ),
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 6, 16, 12),
              child: Column(
                children: [
                  Row(
                    children: [
                      circle(
                        CupertinoIcons.arrow_down_right_arrow_up_left,
                        'Tam ekrandan çık',
                        () {
                          pager.dispose();
                          pager = PageController(initialPage: step);
                          setState(() => cinematic = false);
                        },
                      ),
                      gap(9),
                      Expanded(
                        child: Text(
                          'Adım ${step + 1} / ${r.steps.length}',
                          style: body(16, Colors.white),
                        ),
                      ),
                      circle(
                        listening
                            ? CupertinoIcons.mic_fill
                            : CupertinoIcons.mic,
                        'Sesli pişirme',
                        startVoice,
                        bg: listening ? tone(c) : snow,
                        fg: listening ? snow : ink,
                      ),
                      gap(7),
                      circle(
                        CupertinoIcons.list_bullet,
                        'Malzemeler',
                        ingredients,
                      ),
                    ],
                  ),
                  const Spacer(flex: 2),
                  Expanded(
                    flex: 5,
                    child: Align(
                      alignment: Alignment.bottomCenter,
                      child: SingleChildScrollView(
                        key: ValueKey(step),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            if (listening)
                              eyebrow('DİNLİYOR · İLERİ / GERİ', Colors.white),
                            Text(
                              '${cur.kind} · ${cur.caption}',
                              style: body(14, Colors.white),
                            ),
                            gap(6),
                            Text(
                              cur.title,
                              style: serif(35, color: Colors.white),
                            ),
                            gap(12),
                            Text(
                              cur.instruction,
                              style: body(s.largeText ? 24 : 19, Colors.white),
                            ),
                            gap(12),
                            Text(cur.cue, style: body(15, Colors.white70)),
                            ...[
                              gap(16),
                              action(
                                c,
                                cur.minutes == null
                                    ? 'Serbest sayaç'
                                    : 'Zamanlayıcı · ${cur.minutes} dk',
                                () => sheet(
                                  c,
                                  StepTimer(
                                    bank: s.clocks,
                                    finish: s.ovenChoice,
                                    id: id,
                                    minutes: cur.minutes ?? 5,
                                    manual: cur.minutes == null,
                                    label: '${r.name} · ${cur.title}',
                                  ),
                                ),
                                icon: CupertinoIcons.timer,
                                soft: true,
                              ),
                            ],
                          ],
                        ),
                      ),
                    ),
                  ),
                  gap(17),
                  Row(
                    children: [
                      circle(
                        CupertinoIcons.chevron_left,
                        'Önceki adım',
                        step == 0 ? null : () => turn(step - 1),
                      ),
                      gap(12),
                      Expanded(
                        child: action(
                          c,
                          last ? 'Tarifi tamamla' : 'Sonraki adım',
                          last ? finish : () => turn(step + 1),
                          icon: CupertinoIcons.arrow_right,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  final scroller = ScrollController();
  @override
  void initState() {
    super.initState();
    channel.invokeMethod<void>('keepOn', true).catchError((_) {});
  }

  @override
  void dispose() {
    stopVoice();
    pager.dispose();
    scroller.dispose();
    channel.invokeMethod<void>('keepOn', false).catchError((_) {});
    super.dispose();
  }

  void turn(int n) {
    if (cinematic) {
      setState(() => step = n);
      s.step(r, n);
      HapticFeedback.selectionClick();
      return;
    }
    if (still(context)) {
      pager.jumpToPage(n);
      scroller.jumpTo(0);
    } else {
      pager.animateToPage(
        n,
        duration: pace(context, 330),
        curve: Curves.easeOutCubic,
      );
      scroller.animateTo(
        0,
        duration: pace(context),
        curve: Curves.easeOutCubic,
      );
    }
  }

  void ingredients() {
    sheet(
      context,
      StatefulBuilder(
        builder: (c, set) => Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text('Malzemeler', style: serif(32)),
            gap(8),
            Text(
              '${checked.length} / ${r.ingredients.length} hazır',
              style: body(14, muted),
            ),
            gap(16),
            bar(c, checked.length / r.ingredients.length),
            gap(20),
            for (final i in r.ingredients) ...[
              Press(
                panel(
                  Row(
                    children: [
                      Icon(
                        checked.contains(i.food)
                            ? CupertinoIcons.checkmark_circle_fill
                            : CupertinoIcons.circle,
                        color: tone(c),
                      ),
                      gap(13),
                      Expanded(
                        child: Text(
                          widget.b.label(i.food),
                          style: body(16).copyWith(
                            decoration: checked.contains(i.food)
                                ? TextDecoration.lineThrough
                                : null,
                          ),
                        ),
                      ),
                      Text('${s.edit(r).amount(i)} g', style: body(14, muted)),
                    ],
                  ),
                  pad: 16,
                ),
                () {
                  HapticFeedback.selectionClick();
                  set(() {
                    if (!checked.add(i.food)) {
                      checked.remove(i.food);
                    }
                  });
                },
              ),
              gap(11),
            ],
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext c) {
    final cur = r.steps[step], last = step == r.steps.length - 1;
    if (cinematic) return immersive(c, cur, last);
    return Scaffold(
      appBar: AppBar(
        title: Text(r.name, overflow: TextOverflow.ellipsis),
        leading: const BackButton(),
        actions: [
          IconButton(
            tooltip: 'Sesli pişirme',
            onPressed: startVoice,
            icon: Icon(
              listening ? CupertinoIcons.mic_fill : CupertinoIcons.mic,
            ),
          ),
          IconButton(
            tooltip: 'Tam ekran',
            onPressed: () {
              setState(() => cinematic = true);
            },
            icon: const Icon(CupertinoIcons.arrow_up_left_arrow_down_right),
          ),
          IconButton(
            tooltip: 'Malzemeler',
            onPressed: ingredients,
            icon: const Icon(CupertinoIcons.list_bullet),
          ),
          gap(7),
        ],
      ),
      body: limit(
        ListView(
          controller: scroller,
          physics: bounce,
          padding: const EdgeInsets.fromLTRB(21, 14, 21, 34),
          children: [
            Row(
              children: [
                Expanded(
                  child: Semantics(
                    liveRegion: true,
                    child: Text(
                      'Adım ${step + 1} / ${r.steps.length}',
                      style: body(15, tone(c), FontWeight.w700),
                    ),
                  ),
                ),
                Text(
                  '${s.edit(r).servings} porsiyon · ${r.minutes} dk',
                  style: body(13, muted),
                ),
              ],
            ),
            if (listening)
              Text('Dinliyor · İleri / Geri', style: body(14, tone(c))),
            gap(14),
            Row(
              children: [
                for (int i = 0; i < r.steps.length; i++) ...[
                  if (i > 0) gap(7),
                  Expanded(child: bar(c, i <= step ? 1 : 0)),
                ],
              ],
            ),
            gap(20),
            AspectRatio(
              aspectRatio: 1.53,
              child: ClipRRect(
                borderRadius: rad(26),
                child: PageView(
                  controller: pager,
                  onPageChanged: (i) {
                    setState(() => step = i);
                    s.step(r, i);
                    HapticFeedback.selectionClick();
                  },
                  children: [
                    for (final item in r.steps)
                      Press(
                        photo(item.photo, radius: 0),
                        () => open(c, PhotoAlbum(r, r.position(item.photo))),
                        label: '${item.caption} fotoğrafını büyüt',
                      ),
                  ],
                ),
              ),
            ),
            gap(9),
            Text('${cur.kind} · ${cur.caption}', style: body(13, muted)),
            gap(18),
            AnimatedSwitcher(
              duration: pace(c, 195),
              layoutBuilder: (current, old) => Stack(
                alignment: Alignment.topLeft,
                children: [
                  for (final x in old)
                    Positioned.fill(
                      child: ClipRect(
                        child: OverflowBox(
                          alignment: Alignment.topLeft,
                          maxHeight: double.infinity,
                          child: x,
                        ),
                      ),
                    ),
                  ?current,
                ],
              ),
              child: Column(
                key: ValueKey(step),
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(cur.title, style: serif(32)),
                  gap(12),
                  moveList(c, cur, s.largeText ? 22 : 17),
                  for (final pic in cur.photos.skip(1)) guidePhoto(c, r, pic),
                  cueCard(c, cur, s.largeText ? 18 : 15),
                  if (step == 0) ...[
                    gap(12),
                    Text(r.tip, style: body(s.largeText ? 18 : 15, muted)),
                  ],
                ],
              ),
            ),
            gap(18),
            StepTimer(
              key: ValueKey(step),
              minutes: cur.minutes ?? 5,
              manual: cur.minutes == null,
              bank: s.clocks,
              finish: s.ovenChoice,
              id: '${r.id}-$step',
              label: '${r.name} · ${cur.title}',
            ),
            gap(16),
            action(
              c,
              'Malzemeler',
              ingredients,
              icon: CupertinoIcons.list_bullet,
              soft: true,
            ),
            if (!last) ...[
              gap(22),
              eyebrow('SIRADA'),
              gap(7),
              Text(r.steps[step + 1].title, style: body(17)),
            ],
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(19, 8, 19, 10),
          child: Row(
            children: [
              circle(
                CupertinoIcons.chevron_left,
                'Önceki adım',
                step == 0 ? null : () => turn(step - 1),
              ),
              gap(14),
              Expanded(
                child: Hero(
                  tag: 'cook-${r.id}',
                  child: Material(
                    type: MaterialType.transparency,
                    child: action(
                      c,
                      last ? 'Tarifi tamamla' : 'Sonraki adım',
                      () {
                        if (last) {
                          finish();
                        } else {
                          turn(step + 1);
                        }
                      },
                      icon: last
                          ? CupertinoIcons.check_mark
                          : CupertinoIcons.arrow_right,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class StepTimer extends StatefulWidget {
  final int minutes;
  final KitchenClocks? bank;
  final String id, label;
  final int finish;
  final bool manual;
  const StepTimer({
    this.finish = 0,
    this.manual = false,
    super.key,
    required this.minutes,
    this.bank,
    this.id = 'standalone',
    this.label = 'Zamanlayıcı',
  });
  @override
  State<StepTimer> createState() => _StepTimerState();
}

class _StepTimerState extends State<StepTimer> {
  double lastAngle = 0, turns = 0;

  late final bank = widget.bank ?? KitchenClocks();
  @override
  void dispose() {
    if (widget.bank == null) bank.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext c) => ListenableBuilder(
    listenable: bank,
    builder: (c, _) {
      final id = widget.id, clock = bank.get(id, widget.label, widget.minutes);
      final remaining = clock.remaining, budget = clock.total;
      return panel(
        Column(
          children: [
            Row(
              children: [
                GestureDetector(
                  key: const ValueKey('timer-knob'),
                  behavior: HitTestBehavior.opaque,
                  onPanStart: (d) {
                    lastAngle =
                        (d.localPosition - const Offset(43, 43)).direction;
                    turns = 0;
                  },
                  onPanUpdate: (d) {
                    final vector = d.localPosition - const Offset(43, 43);
                    if (vector.distance < 10) return;
                    final angle = vector.direction;
                    turns +=
                        (angle - lastAngle + 3 * math.pi) % (2 * math.pi) -
                        math.pi;
                    lastAngle = angle;
                    final delta = (turns / (math.pi / 6)).truncate();
                    if (delta != 0) {
                      turns -= delta * math.pi / 6;
                      HapticFeedback.selectionClick();
                      bank.adjust(id, clock, delta * 60);
                    }
                  },
                  child: SizedBox.square(
                    dimension: 86,
                    child: Stack(
                      alignment: Alignment.center,
                      children: [
                        Positioned.fill(
                          child: DecoratedBox(
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              boxShadow: remaining <= 60 && clock.running
                                  ? [
                                      BoxShadow(
                                        color: tone(c).withValues(
                                          alpha: remaining.isEven ? .35 : .18,
                                        ),
                                        blurRadius: 20,
                                      ),
                                    ]
                                  : null,
                            ),
                            child: CustomPaint(painter: _Dial(0, tone(c))),
                          ),
                        ),
                        SizedBox.square(
                          dimension: 55,
                          child: CircularProgressIndicator(
                            value: remaining / budget,
                            strokeWidth: 4,
                            strokeCap: StrokeCap.round,
                            backgroundColor: line,
                            color: tone(c),
                          ),
                        ),
                        Transform.rotate(
                          angle: (remaining / 60) * math.pi / 6,
                          child: Align(
                            alignment: Alignment.topCenter,
                            child: Icon(
                              CupertinoIcons.arrowtriangle_down_fill,
                              color: tone(c),
                              size: 14,
                            ),
                          ),
                        ),
                        Icon(CupertinoIcons.timer, size: 23, color: tone(c)),
                      ],
                    ),
                  ),
                ),
                gap(20),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        remaining == 0
                            ? 'Süre doldu'
                            : widget.manual
                            ? 'Serbest sayaç'
                            : 'Adım zamanlayıcısı',
                        style: body(13, muted),
                      ),
                      Text(
                        '${(remaining ~/ 60).toString().padLeft(2, '0')}:${(remaining % 60).toString().padLeft(2, '0')}',
                        style: body(32, ink, FontWeight.w700).copyWith(
                          fontFeatures: [const FontFeature.tabularFigures()],
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
            gap(12),
            Text(
              widget.manual
                  ? 'Serbest süreyi kadranla ayarla. Tarif için sabit süre yok.'
                  : 'Süreyi ayarlamak için kadranı çevir.',
              style: body(13, muted),
            ),
            gap(12),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                IconButton.filledTonal(
                  tooltip: 'Zamanlayıcıyı sıfırla',
                  onPressed: () => bank.remove(id),
                  icon: const Icon(CupertinoIcons.refresh),
                ),
                TextButton(
                  onPressed: () => bank.adjust(id, clock, 60),
                  child: const Text('+1 dk'),
                ),
                IconButton.filled(
                  tooltip: clock.running
                      ? 'Zamanlayıcıyı duraklat'
                      : 'Zamanlayıcıyı başlat',
                  onPressed: () {
                    bank.toggle(id, clock);
                    if (clock.running) {
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        if (c.mounted) {
                          Scrollable.ensureVisible(
                            c,
                            alignment: .5,
                            duration: pace(c, 420),
                            curve: Curves.easeOutCubic,
                          );
                        }
                      });
                    }
                  },
                  icon: Icon(
                    clock.running
                        ? CupertinoIcons.pause_fill
                        : CupertinoIcons.play_fill,
                  ),
                ),
              ],
            ),
            if (bank.entries.containsKey(id)) ...[
              gap(10),
              Oven(
                key: ValueKey(id),
                clock: clock,
                id: id,
                finish: widget.finish,
              ),
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: Text(
                  remaining == 0
                      ? 'Süre doldu · Yemeğini kontrol et'
                      : clock.running
                      ? 'Pişirme sürüyor'
                      : 'Zamanlayıcı duraklatıldı',
                  style: body(14, tone(c)),
                ),
              ),
            ],
          ],
        ),
      );
    },
  );
}

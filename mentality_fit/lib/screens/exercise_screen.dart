import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../hareket/bilgi.dart';
import '../hareket/canli_karakter.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'ar_screen.dart';
import 'compose_screen.dart';
import 'workout_tab.dart' show SetTile, fmtKg;

/// Hareket sayfası: canlı gösterim, nasıl yapılır adımları ve set girişi.
class ExerciseScreen extends StatefulWidget {
  final Exercise exercise;
  const ExerciseScreen({super.key, required this.exercise});
  @override
  State<ExerciseScreen> createState() => _ExerciseScreenState();
}

class _ExerciseScreenState extends State<ExerciseScreen> {
  late double _weight;
  late int _reps;
  bool _playing = true, _yavas = false;
  int? _hata; // modelde gösterilen sık hata
  final _kumanda = KarakterKumandasi();
  final _scroll = ScrollController();
  late final KarakterBilgisi? _bilgi = karakterOf(widget.exercise);

  @override
  void dispose() {
    _kumanda.dispose();
    _scroll.dispose();
    super.dispose();
  }

  void _oynat() {
    setState(() => _playing = !_playing);
    _kumanda.oynat(_playing);
  }

  void _hataGoster(int i) {
    setState(() => _hata = _hata == i ? null : i);
    _kumanda.hata(_hata);
    // Karakter yukarıda; yanlışı görünsün.
    if (_hata != null) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 450), curve: Curves.easeOutCubic);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final last = StoreScope.of(context).setsFor(widget.exercise.id).firstOrNull;
    _weight = last?.weight ?? (widget.exercise.bodyweight ? 0 : 20);
    _reps = last?.reps ?? (widget.exercise.timed ? 30 : 10);
  }

  Future<void> _save() async {
    final store = StoreScope.of(context);
    await store.addSet(WorkoutSet(widget.exercise.id, _weight, _reps, DateTime.now()));
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
        content: Text('Set kaydedildi, +${AppStore.xpPerSet} XP'),
        duration: const Duration(seconds: 2)));
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final store = StoreScope.of(context);
    final history = store.setsFor(e.id).take(5).toList();
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: ListView(controller: _scroll, padding: EdgeInsets.zero, children: [
        // Canlı gösterim
        Container(
          color: MFColors.surface,
          padding: EdgeInsets.fromLTRB(8, top + 4, 8, 0),
          child: Column(children: [
            Row(children: [
              IconButton(
                tooltip: 'Geri',
                onPressed: () => Navigator.pop(context),
                icon: Icon(Icons.arrow_back_rounded, color: MFColors.text),
              ),
              const Spacer(),
              IconButton(
                tooltip: _playing ? 'Durdur' : 'Oynat',
                onPressed: _oynat,
                icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: MFColors.text),
              ),
            ]),
            SizedBox(
              height: 330,
              child: Stack(fit: StackFit.expand, children: [
                if (_bilgi != null)
                  CanliKarakter(
                    exerciseId: e.id,
                    bilgi: _bilgi,
                    kadin: store.body?.sex == 'Kadın',
                    zemin: MFColors.surface,
                    kumanda: _kumanda,
                    playing: _playing,
                  ),
                if (_hata != null)
                  Align(
                    alignment: Alignment.topCenter,
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
                      decoration: BoxDecoration(
                          color: MFColors.accent, borderRadius: BorderRadius.circular(20)),
                      child: const Text('Yanlış yapılışı',
                          style: TextStyle(color: MFColors.onAccent, fontWeight: FontWeight.w800)),
                    ),
                  ),
              ]),
            ),
            ListenableBuilder(
              listenable: _kumanda,
              builder: (_, _) => !_kumanda.hazir
                  ? const SizedBox(height: 12)
                  : Wrap(alignment: WrapAlignment.center, spacing: 4, children: [
                      for (final (ad, yon) in const [('Ön', 'front'), ('Yan', 'side'), ('Arka', 'back')])
                        TextButton(onPressed: () => _kumanda.bak(yon), child: Text(ad)),
                      TextButton(
                        onPressed: () {
                          setState(() => _yavas = !_yavas);
                          _kumanda.hiz(_yavas ? .4 : 1);
                        },
                        child: Text(_yavas ? 'Normal hız' : 'Yavaş çekim'),
                      ),
                    ]),
            ),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.name, style: MFText.display.copyWith(fontSize: 38)),
            const SizedBox(height: 4),
            Text('Çalışan bölge: ${e.muscle}', style: MFText.muted),
            if (e.equipment.isNotEmpty)
              Text('Ekipman: ${e.equipment}, seviye: ${e.level}', style: MFText.muted),
            if (_bilgi != null) ...[
              const SizedBox(height: 14),
              Wrap(spacing: 14, runSpacing: 6, children: [
                for (final (ad, yuk) in _bilgi.kaslar)
                  Row(mainAxisSize: MainAxisSize.min, children: [
                    // Modeldeki renklerin aynısı: çok çalışan kırmızı, az çalışan sarı.
                    Icon(Icons.circle, size: 12, color: yuk > .75
                        ? const Color(0xFFE0483D)
                        : yuk > .45 ? const Color(0xFFFA965C) : const Color(0xFFFFD180)),
                    const SizedBox(width: 6),
                    Text(ad, style: MFText.small),
                  ]),
              ]),
            ],
            if (_bilgi != null) ...[
              const SizedBox(height: 16),
              OutlinedButton.icon(
                onPressed: () => odandaGoster(context, e, _bilgi),
                icon: const Icon(Icons.view_in_ar_rounded),
                label: const Text('Nasıl yapılıyor? Odanda göster'),
              ),
            ],
            const SizedBox(height: 14),
            const FutureBadge(text: 'Yapay zeka koçu kapalı, gelecekte'),
            const SizedBox(height: 22),
            // Set girişi
            MFCard(
              child: Column(children: [
                if (!e.bodyweight) ...[
                  _Stepper(
                    label: 'Ağırlık',
                    unit: 'kg',
                    value: fmtKg(_weight),
                    onMinus: () => setState(() => _weight = (_weight - 2.5).clamp(0, 500)),
                    onPlus: () => setState(() => _weight = (_weight + 2.5).clamp(0, 500)),
                  ),
                  Divider(height: 22, color: MFColors.line),
                ],
                _Stepper(
                  label: e.timed ? 'Süre' : 'Tekrar',
                  unit: e.timed ? 'sn' : '',
                  value: '$_reps',
                  onMinus: () => setState(() => _reps = (_reps - (e.timed ? 5 : 1)).clamp(1, 600)),
                  onPlus: () => setState(() => _reps = (_reps + (e.timed ? 5 : 1)).clamp(1, 600)),
                ),
                const SizedBox(height: 18),
                FilledButton(onPressed: _save, child: const Text('Seti kaydet')),
              ]),
            ),
            if (history.isNotEmpty) ...[
              const SizedBox(height: 26),
              Row(children: [
                Expanded(child: Text('Son setlerin', style: MFText.heading)),
                TextButton.icon(
                  onPressed: () => shareToMedia(context,
                      tag: 'antrenman',
                      text: '${e.name} yaptım.',
                      exercise: e.id,
                      stats: [
                        ('Set', '${store.todaySets.where((s) => s.exerciseId == e.id).length}'),
                        if (store.bestWeight(e.id) > 0)
                          ('En iyi ağırlık', '${fmtKg(store.bestWeight(e.id))} kg'),
                        ('Antrenman serisi', '${store.streak} gün'),
                      ].where((s) => s != const ('Set', '0')).toList()),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Medyada paylaş'),
                ),
              ]),
              const SizedBox(height: 4),
              MFCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  for (var i = 0; i < history.length; i++) ...[
                    if (i > 0) Divider(height: 1, indent: 18, color: MFColors.line),
                    SetTile(set: history[i], showName: false),
                  ],
                ]),
              ),
            ],
            const SizedBox(height: 26),
            Text('Nasıl yapılır', style: MFText.heading),
            const SizedBox(height: 12),
            for (var i = 0; i < e.steps.length; i++)
              Padding(
                padding: const EdgeInsets.only(bottom: 14),
                child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Container(
                    width: 28,
                    height: 28,
                    alignment: Alignment.center,
                    decoration:
                        const BoxDecoration(color: MFColors.accent, shape: BoxShape.circle),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: MFColors.onAccent, fontWeight: FontWeight.w900, fontSize: 13)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text(e.steps[i], style: MFText.body)),
                ]),
              ),
            if (_bilgi != null && _bilgi.hatalar.isNotEmpty) ...[
              const SizedBox(height: 12),
              Text('Sık yapılan hatalar', style: MFText.heading),
              const SizedBox(height: 4),
              ListenableBuilder(
                listenable: _kumanda,
                builder: (_, _) => Text(
                    _kumanda.hazir ? 'Birine dokun, karakter yanlışını göstersin.' : 'Bunlara dikkat et.',
                    style: MFText.muted),
              ),
              const SizedBox(height: 8),
              for (final (yazi, i) in _bilgi.hatalar)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Material(
                    color: _hata == i ? MFColors.accent : MFColors.surface,
                    borderRadius: BorderRadius.circular(16),
                    child: ListTile(
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                      onTap: () => _kumanda.hazir ? _hataGoster(i) : null,
                      leading: Icon(_hata == i ? Icons.replay_rounded : Icons.close_rounded,
                          color: _hata == i ? MFColors.onAccent : MFColors.bright),
                      title: Text(yazi,
                          style: TextStyle(
                              fontWeight: FontWeight.w700,
                              color: _hata == i ? MFColors.onAccent : MFColors.text)),
                      subtitle: _hata == i
                          ? const Text('Doğrusuna dönmek için dokun',
                              style: TextStyle(color: MFColors.onAccent))
                          : null,
                    ),
                  ),
                ),
              const SizedBox(height: 8),
            ],
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 32),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MFColors.tile,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Icon(Icons.tips_and_updates_rounded, color: MFColors.textSoft),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(e.tip,
                        style: MFText.body.copyWith(
                            color: MFColors.textSoft, fontWeight: FontWeight.w700))),
              ]),
            ),
          ]),
        ),
      ]),
    );
  }
}

class _Stepper extends StatelessWidget {
  final String label;
  final String unit;
  final String value;
  final VoidCallback onMinus;
  final VoidCallback onPlus;
  const _Stepper(
      {required this.label,
      required this.unit,
      required this.value,
      required this.onMinus,
      required this.onPlus});

  @override
  Widget build(BuildContext context) {
    Widget btn(IconData icon, VoidCallback f, bool primary, String tip) => Material(
          color: primary ? MFColors.accent : MFColors.tile,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: f,
            child: Tooltip(
              message: tip,
              child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(icon, color: primary ? MFColors.onAccent : MFColors.textSoft)),
            ),
          ),
        );
    return Row(children: [
      Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
      const Spacer(),
      btn(Icons.remove_rounded, onMinus, false, '$label azalt'),
      SizedBox(
        width: 92,
        child: Text.rich(
          TextSpan(children: [
            TextSpan(
                text: value,
                style: const TextStyle(fontSize: 28, fontWeight: FontWeight.w900, letterSpacing: -1)),
            if (unit.isNotEmpty)
              TextSpan(text: ' $unit', style: MFText.small),
          ]),
          textAlign: TextAlign.center,
        ),
      ),
      btn(Icons.add_rounded, onPlus, true, '$label artır'),
    ]);
  }
}

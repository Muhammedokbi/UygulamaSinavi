import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_animation.dart';
import '../data/rep_counter.dart' show trackSpecs;
import 'live_coach_screen.dart';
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
  bool _playing = true;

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
    if (store.shouldAskToSignIn) await showSaveProgressSheet(context);
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.exercise;
    final store = StoreScope.of(context);
    final history = store.setsFor(e.id).take(5).toList();
    final top = MediaQuery.paddingOf(context).top;
    return Scaffold(
      body: ListView(padding: EdgeInsets.zero, children: [
        // Canlı gösterim
        Container(
          color: MFColors.blaze,
          padding: EdgeInsets.fromLTRB(8, top + 4, 8, 0),
          child: Column(children: [
            Row(children: [
              IconButton(
                tooltip: 'Geri',
                onPressed: () => Navigator.pop(context),
                icon: const Icon(Icons.arrow_back_rounded, color: MFColors.paper),
              ),
              const Spacer(),
              IconButton(
                tooltip: _playing ? 'Durdur' : 'Oynat',
                onPressed: () => setState(() => _playing = !_playing),
                icon: Icon(_playing ? Icons.pause_rounded : Icons.play_arrow_rounded,
                    color: MFColors.paper),
              ),
            ]),
            SizedBox(
              height: 270,
              child: ExerciseAnimation(
                exerciseId: e.id,
                playing: _playing,
                figure: MFColors.paper,
                accent: MFColors.ink,
              ),
            ),
            const SizedBox(height: 18),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(e.name, style: MFText.display.copyWith(fontSize: 38)),
            const SizedBox(height: 4),
            Text('Çalışan bölge: ${e.muscle}', style: MFText.muted),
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
                  const Divider(height: 22, color: MFColors.line),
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
                if (trackSpecs.containsKey(e.id)) ...[
                  const SizedBox(height: 10),
                  OutlinedButton.icon(
                    onPressed: () => Navigator.of(context).push(MaterialPageRoute(
                        builder: (_) => LiveCoachScreen(initialExerciseId: e.id))),
                    icon: const Icon(Icons.videocam_rounded),
                    label: const Text('Kamerayla birlikte yapalım'),
                    style: OutlinedButton.styleFrom(
                      foregroundColor: MFColors.ink,
                      minimumSize: const Size.fromHeight(54),
                      side: const BorderSide(color: MFColors.ink, width: 2),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      textStyle: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15),
                    ),
                  ),
                ],
              ]),
            ),
            if (history.isNotEmpty) ...[
              const SizedBox(height: 26),
              const Text('Son setlerin', style: MFText.heading),
              const SizedBox(height: 10),
              MFCard(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Column(children: [
                  for (var i = 0; i < history.length; i++) ...[
                    if (i > 0) const Divider(height: 1, indent: 18, color: MFColors.line),
                    SetTile(set: history[i], showName: false),
                  ],
                ]),
              ),
            ],
            const SizedBox(height: 26),
            const Text('Nasıl yapılır', style: MFText.heading),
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
                        const BoxDecoration(color: MFColors.ink, shape: BoxShape.circle),
                    child: Text('${i + 1}',
                        style: const TextStyle(
                            color: MFColors.paper, fontWeight: FontWeight.w900, fontSize: 13)),
                  ),
                  const SizedBox(width: 14),
                  Expanded(child: Text(e.steps[i], style: MFText.body)),
                ]),
              ),
            Container(
              margin: const EdgeInsets.only(top: 4, bottom: 32),
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: MFColors.peach,
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                const Icon(Icons.tips_and_updates_rounded, color: MFColors.ember),
                const SizedBox(width: 12),
                Expanded(
                    child: Text(e.tip,
                        style: MFText.body.copyWith(
                            color: MFColors.ember, fontWeight: FontWeight.w700))),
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
          color: primary ? MFColors.blaze : MFColors.peach,
          shape: const CircleBorder(),
          child: InkWell(
            customBorder: const CircleBorder(),
            onTap: f,
            child: Tooltip(
              message: tip,
              child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(icon, color: primary ? MFColors.paper : MFColors.ember)),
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

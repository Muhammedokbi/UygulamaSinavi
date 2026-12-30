import 'package:material_ui/material_ui.dart';

import '../data/future_services.dart';
import '../data/store.dart';
import '../screens/onboarding.dart' show goals;
import '../theme.dart';
import '../widgets/common.dart';

/// Kilit kalkınca false yapılacak.
const aiProgramLocked = true;

class AiProgramTab extends StatelessWidget {
  const AiProgramTab({super.key});
  @override
  Widget build(BuildContext context) {
    return Column(children: [
      const SafeArea(
        bottom: false,
        child: Padding(padding: EdgeInsets.fromLTRB(20, 16, 20, 4), child: _GameCard()),
      ),
      Expanded(
        child: MediaQuery.removePadding(
            context: context, removeTop: true, child: _program()),
      ),
    ]);
  }

  Widget _program() {
    const body = _AiProgramBody();
    if (!aiProgramLocked) return body;
    return const ComingSoonOverlay(
      icon: Icons.auto_awesome,
      title: 'Yapay zeka antrenman programı',
      description:
          'Hedefine, seviyene ve haftalık gün sayına göre sana özel program yakında burada oluşturulacak.',
      child: body,
    );
  }
}

/// Oyunun yeri. Oyun eklenince bu kart onu açacak.
class _GameCard extends StatelessWidget {
  const _GameCard();
  @override
  Widget build(BuildContext context) => const MFCard(
        color: MFColors.blaze,
        child: Row(children: [
          Icon(Icons.sports_esports_rounded, color: MFColors.paper, size: 52),
          SizedBox(width: 16),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('Oyun',
                  style: TextStyle(
                      color: MFColors.paper, fontSize: 24, fontWeight: FontWeight.w900)),
              SizedBox(height: 2),
              Text('Set aralarında oynanacak oyun burada açılacak.',
                  style: TextStyle(color: MFColors.paper, fontSize: 14, height: 1.35)),
              SizedBox(height: 10),
              FutureBadge(text: 'Hazırlanıyor'),
            ]),
          ),
        ]),
      );
}

class _AiProgramBody extends StatefulWidget {
  const _AiProgramBody();
  @override
  State<_AiProgramBody> createState() => _AiProgramBodyState();
}

class _AiProgramBodyState extends State<_AiProgramBody> {
  final WorkoutProgramGenerator _generator = DemoProgramGenerator();
  String _level = 'Orta';
  int _days = 3;
  List<ProgramDay> _program = const [];
  bool _loading = false;

  Future<void> _generate() async {
    setState(() => _loading = true);
    final goal = StoreScope.of(context).profile.goal;
    final result = await _generator.generate(
        ProgramRequest(goal: goals.contains(goal) ? goal : goals.first, level: _level, daysPerWeek: _days));
    if (!mounted) return;
    setState(() {
      _program = result;
      _loading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
        const Text('AI Program',
            style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: MFColors.ink)),
        const SizedBox(height: 16),
        MFCard(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            const Text('Seviye', style: TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 8),
            SegmentedButton<String>(
              segments: const [
                ButtonSegment(value: 'Başlangıç', label: Text('Başlangıç')),
                ButtonSegment(value: 'Orta', label: Text('Orta')),
                ButtonSegment(value: 'İleri', label: Text('İleri')),
              ],
              selected: {_level},
              onSelectionChanged: (s) => setState(() => _level = s.first),
            ),
            const SizedBox(height: 16),
            Text('Haftada $_days gün', style: const TextStyle(fontWeight: FontWeight.w800)),
            Slider(
                value: _days.toDouble(),
                min: 2,
                max: 6,
                divisions: 4,
                onChanged: (v) => setState(() => _days = v.round())),
          ]),
        ),
        const SizedBox(height: 14),
        FilledButton.icon(
          onPressed: _loading ? null : _generate,
          icon: const Icon(Icons.auto_awesome),
          label: const Text('Programımı oluştur'),
        ),
        const SizedBox(height: 14),
        for (final d in _program)
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: MFCard(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(d.title, style: const TextStyle(fontWeight: FontWeight.w900)),
                for (final e in d.exercises) Text('• $e'),
              ]),
            ),
          ),
        if (_program.isEmpty)
          const MFCard(
              child: Text('Örnek program: Gün 1 İtiş, Gün 2 Çekiş, Gün 3 Bacak',
                  style: TextStyle(color: MFColors.inkSoft))),
      ]),
    );
  }
}

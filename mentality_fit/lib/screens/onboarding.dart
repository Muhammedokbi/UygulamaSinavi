import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_animation.dart';

const goals = ['Kas kazanmak', 'Yağ yakmak', 'Güç', 'Formda kalmak'];

class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});
  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _count = 5;
  final _page = PageController();
  int _index = 0;

  bool get _isLast => _index == _count - 1;

  void _next() {
    if (_isLast) {
      StoreScope.of(context).completeOnboarding();
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _page.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    const fg = MFColors.text;
    return ColoredBox(
      color: MFColors.surface,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        body: SafeArea(
          child: Column(children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 14, 20, 0),
              child: Row(children: [
                for (var i = 0; i < _count; i++) ...[
                  if (i > 0) const SizedBox(width: 6),
                  Expanded(
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 250),
                      height: 6,
                      decoration: BoxDecoration(
                        color: i <= _index
                            ? fg
                            : fg.withValues(alpha: .3),
                        borderRadius: BorderRadius.circular(3),
                      ),
                    ),
                  ),
                ],
              ]),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 8, 0),
              child: Row(children: [
                const DemoBadge(onAccent: true),
                const Spacer(),
                if (!_isLast)
                  TextButton(
                    onPressed: StoreScope.of(context).completeOnboarding,
                    style: TextButton.styleFrom(foregroundColor: fg),
                    child: const Text('Geç', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
              ]),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (i) {
                  setState(() => _index = i);
                },
                children: [
                  _InfoPage(
                    hero: Image.asset('assets/logo.png',
                        semanticLabel: 'MENTALITY FIT logosu'),
                    title: 'MENTALITY\nFIT',
                    big: true,
                    body: 'Güçlü beden, güçlü zihinle başlar. Nasıl çalıştığını dört adımda gösterelim.',
                  ),
                  const _InfoPage(
                    hero: _PairHero((Icons.home_rounded, 'Ev'), (Icons.fitness_center_rounded, 'Salon')),
                    title: 'Evde ya da salonda',
                    body: 'Yüzlerce hareket arasından seç, kas grubuna göre süz, adıyla ara.',
                  ),
                  const _InfoPage(
                    hero: ExerciseAnimation(
                        exerciseId: 'airsquat', figure: MFColors.text, accent: MFColors.bright),
                    title: 'Birlikte mi, tek başına mı?',
                    body: 'Birlikte seçince kamera hareketi izler, doğruyu ve yanlışı söyler. Tek başına seçince figür gösterir.',
                  ),
                  const _InfoPage(
                    hero: _PairHero((Icons.restaurant_rounded, 'Yemek'), (Icons.water_drop_rounded, 'Su')),
                    title: 'Yemek ve su da burada',
                    body: 'Pişirdiğin tarifin kalorisi ve proteini günlük hedefine işlenir. Tarifler hedefine göre önerilir.',
                  ),
                  const _InfoPage(
                    hero: _StreakHero(),
                    title: 'Seriyi büyüt',
                    body: 'Antrenman, su ve kilo ana ekrandaki widget\'larda görünür. Şimdi hesabını aç, bilgilerini gir ve başla.',
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: FilledButton(
                onPressed: _next,
                style: FilledButton.styleFrom(
                    backgroundColor: MFColors.text, foregroundColor: MFColors.surface),
                child: Text(_isLast ? 'Başlayalım' : 'Devam'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

}

class _InfoPage extends StatelessWidget {
  final Widget hero;
  final String title;
  final String body;
  final bool big;
  const _InfoPage({required this.hero, required this.title, required this.body, this.big = false});
  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 300, maxHeight: 300),
              child: AspectRatio(aspectRatio: 1, child: hero),
            ),
          ),
        ),
        Text(title,
            style: MFText.display.copyWith(
                color: MFColors.text,
                fontSize: big ? 60 : 38,
                letterSpacing: big ? -2.5 : -1.2,
                height: big ? .92 : 1.02)),
        const SizedBox(height: 14),
        Text(body,
            style: const TextStyle(
                color: MFColors.text, fontSize: 17, height: 1.45, fontWeight: FontWeight.w500)),
        const SizedBox(height: 12),
      ]),
    );
  }
}

class _StreakHero extends StatelessWidget {
  const _StreakHero();
  @override
  Widget build(BuildContext context) {
    return Column(mainAxisAlignment: MainAxisAlignment.center, children: [
      const Icon(Icons.local_fire_department_rounded, size: 150, color: MFColors.text),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 7; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: i < 5 ? MFColors.text : MFColors.accent.withValues(alpha: .5),
              shape: BoxShape.circle,
            ),
            child: i < 5
                ? const Icon(Icons.check_rounded, size: 18, color: MFColors.accent)
                : null,
          ),
      ]),
    ]);
  }
}

/// Yan yana iki simge.
class _PairHero extends StatelessWidget {
  final (IconData, String) a;
  final (IconData, String) b;
  const _PairHero(this.a, this.b);
  @override
  Widget build(BuildContext context) {
    Widget tile((IconData, String) t) => Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 104,
            height: 104,
            decoration:
                BoxDecoration(color: MFColors.text, borderRadius: BorderRadius.circular(32)),
            child: Icon(t.$1, size: 52, color: MFColors.accent),
          ),
          const SizedBox(height: 10),
          Text(t.$2,
              style: const TextStyle(
                  color: MFColors.text, fontSize: 16, fontWeight: FontWeight.w800)),
        ]);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [tile(a), tile(b)]);
  }
}

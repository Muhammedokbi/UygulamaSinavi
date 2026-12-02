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
  final _name = TextEditingController();
  int _index = 0;
  String _goal = goals.first;

  bool get _isLast => _index == _count - 1;

  void _next() {
    if (_isLast) {
      StoreScope.of(context).completeOnboarding(_name.text, _goal);
    } else {
      _page.nextPage(duration: const Duration(milliseconds: 380), curve: Curves.easeOutCubic);
    }
  }

  @override
  void dispose() {
    _page.dispose();
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final onOrange = !_isLast;
    final fg = onOrange ? MFColors.paper : MFColors.ink;
    return AnimatedContainer(
      duration: const Duration(milliseconds: 300),
      color: onOrange ? MFColors.blaze : MFColors.cream,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: true,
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
                            : fg.withValues(alpha: onOrange ? .3 : .15),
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
                DemoBadge(onOrange: onOrange),
                const Spacer(),
                if (!_isLast)
                  TextButton(
                    onPressed: () => _page.animateToPage(_count - 1,
                        duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic),
                    style: TextButton.styleFrom(foregroundColor: fg),
                    child: const Text('Atla', style: TextStyle(fontWeight: FontWeight.w800)),
                  ),
              ]),
            ),
            Expanded(
              child: PageView(
                controller: _page,
                onPageChanged: (i) {
                  FocusScope.of(context).unfocus();
                  setState(() => _index = i);
                },
                children: [
                  _InfoPage(
                    hero: Image.asset('assets/logo.png',
                        semanticLabel: 'MENTALITY FIT logosu'),
                    title: 'MENTALITY\nFIT',
                    big: true,
                    body: 'Güçlü beden, güçlü zihinle başlar. Seni dört adımda uygulamayla tanıştıralım.',
                  ),
                  const _InfoPage(
                    hero: ExerciseAnimation(
                        exerciseId: 'ohp', figure: MFColors.paper, accent: MFColors.ink),
                    title: 'Her hareketi izle, her seti kaydet',
                    body: 'Hareketi seç, nasıl yapıldığını canlı izle. Ağırlığı ve tekrarı gir, her set 10 XP kazandırır.',
                  ),
                  const _InfoPage(
                    hero: _StreakHero(),
                    title: 'Seriyi büyüt',
                    body: 'Her gün antrenman yaptıkça ateşin büyür. Günde 5 set hedefini tamamla, seviye atla.',
                  ),
                  const _InfoPage(
                    hero: _SoonHero(),
                    title: 'Sırada yapay zeka var',
                    body: 'Sana özel antrenman programı, yemek planları ve kamerayla yemek analizi yakında geliyor.',
                  ),
                  _goalPage(),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 18),
              child: FilledButton(
                onPressed: _next,
                style: onOrange
                    ? FilledButton.styleFrom(
                        backgroundColor: MFColors.paper, foregroundColor: MFColors.blaze)
                    : null,
                child: Text(_isLast ? 'Antrenmana başla' : 'Devam'),
              ),
            ),
          ]),
        ),
      ),
    );
  }

  Widget _goalPage() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 18, 20, 12),
      children: [
        const Text('Seni tanıyalım', style: MFText.display),
        const SizedBox(height: 8),
        const Text('Adını ve hedefini seç; ekranlar sana göre şekillensin.', style: MFText.muted),
        const SizedBox(height: 22),
        TextField(
          controller: _name,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          decoration: const InputDecoration(labelText: 'Adın'),
        ),
        const SizedBox(height: 22),
        const Text('Hedefin', style: MFText.heading),
        const SizedBox(height: 10),
        Wrap(spacing: 10, runSpacing: 10, children: [
          for (final g in goals)
            ChoiceChip(
              label: Text(g),
              selected: _goal == g,
              onSelected: (_) => setState(() => _goal = g),
              showCheckmark: false,
              labelStyle: TextStyle(
                  fontWeight: FontWeight.w800,
                  fontSize: 15,
                  color: _goal == g ? MFColors.paper : MFColors.ink),
              selectedColor: MFColors.blaze,
              backgroundColor: MFColors.paper,
              side: BorderSide.none,
              padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
            ),
        ]),
      ],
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
                color: MFColors.paper,
                fontSize: big ? 60 : 38,
                letterSpacing: big ? -2.5 : -1.2,
                height: big ? .92 : 1.02)),
        const SizedBox(height: 14),
        Text(body,
            style: const TextStyle(
                color: MFColors.paper, fontSize: 17, height: 1.45, fontWeight: FontWeight.w500)),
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
      const Icon(Icons.local_fire_department_rounded, size: 150, color: MFColors.paper),
      const SizedBox(height: 12),
      Row(mainAxisAlignment: MainAxisAlignment.center, children: [
        for (var i = 0; i < 7; i++)
          Container(
            margin: const EdgeInsets.symmetric(horizontal: 4),
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: i < 5 ? MFColors.paper : MFColors.ember.withValues(alpha: .5),
              shape: BoxShape.circle,
            ),
            child: i < 5
                ? const Icon(Icons.check_rounded, size: 18, color: MFColors.blaze)
                : null,
          ),
      ]),
    ]);
  }
}

class _SoonHero extends StatelessWidget {
  const _SoonHero();
  @override
  Widget build(BuildContext context) {
    Widget tile(IconData i, String l) => Column(mainAxisSize: MainAxisSize.min, children: [
          Container(
            width: 84,
            height: 84,
            decoration: BoxDecoration(
                color: MFColors.paper, borderRadius: BorderRadius.circular(26)),
            child: Icon(i, size: 40, color: MFColors.blaze),
          ),
          const SizedBox(height: 8),
          Text(l,
              style: const TextStyle(color: MFColors.paper, fontWeight: FontWeight.w800)),
        ]);
    return Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
      tile(Icons.auto_awesome_rounded, 'AI program'),
      tile(Icons.restaurant_rounded, 'Yemek'),
      tile(Icons.photo_camera_rounded, 'Kamera'),
    ]);
  }
}

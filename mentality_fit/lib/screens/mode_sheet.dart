import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../hareket/bilgi.dart';
import '../theme.dart';
import '../widgets/exercise_animation.dart';
import 'exercise_screen.dart';
import 'live_coach_screen.dart';

/// Harekete girerken sorulur: "Birlikte mi, tek başına mı?"
Future<void> openExercise(BuildContext context, Exercise e) async {
  final takip = kameraTakibi(e);
  final together = await showModalBottomSheet<bool>(
    context: context,
    backgroundColor: MFColors.bg,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(30))),
    builder: (ctx) => SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 14, 20, 20),
        child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
          Center(
            child: Container(
                width: 44,
                height: 5,
                decoration: BoxDecoration(
                    color: MFColors.line, borderRadius: BorderRadius.circular(4))),
          ),
          const SizedBox(height: 18),
          Row(children: [
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(4),
              decoration: BoxDecoration(
                  color: MFColors.tile, borderRadius: BorderRadius.circular(20)),
              child: ExerciseAnimation(exerciseId: e.id),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(e.name, style: MFText.heading),
                const SizedBox(height: 2),
                Text(e.muscle, style: MFText.muted),
              ]),
            ),
          ]),
          const SizedBox(height: 20),
          Text('Birlikte mi, tek başına mı?', style: MFText.title),
          const SizedBox(height: 14),
          _Choice(
            icon: Icons.videocam_rounded,
            title: 'Birlikte',
            text: takip.yap().sureli
                ? 'Kamera açılır, vücudunu izler; doğru yaptığın süreyi sayar.'
                : takip.ayrinti
                    ? 'Kamera açılır, vücudunu izler; doğru ve yanlış tekrarları söyler.'
                    : 'Kamera açılır, tekrarlarını 3D karakterin hareketiyle karşılaştırır.',
            primary: true,
            onTap: () => Navigator.pop(ctx, true),
          ),
          const SizedBox(height: 12),
          _Choice(
            icon: Icons.smart_toy_rounded,
            title: 'Tek başına',
            text: '3D karakter hareketi gösterir, setleri kendin girersin. Yapay zeka kapalı kalır.',
            onTap: () => Navigator.pop(ctx, false),
          ),
        ]),
      ),
    ),
  );
  if (together == null || !context.mounted) return;
  await Navigator.of(context).push(MaterialPageRoute<void>(
      builder: (_) =>
          together ? LiveCoachScreen(initialExerciseId: e.id) : ExerciseScreen(exercise: e)));
}

class _Choice extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final bool primary;
  final VoidCallback? onTap;
  const _Choice(
      {required this.icon,
      required this.title,
      required this.text,
      this.primary = false,
      required this.onTap});
  @override
  Widget build(BuildContext context) {
    final off = onTap == null;
    final dark = primary && !off;
    return Semantics(
      button: true,
      enabled: !off,
      child: Material(
        color: dark ? MFColors.accent : MFColors.surface,
        borderRadius: BorderRadius.circular(22),
        child: InkWell(
          borderRadius: BorderRadius.circular(22),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(children: [
              Container(
                width: 52,
                height: 52,
                decoration: BoxDecoration(
                    color: off ? MFColors.line : (dark ? MFColors.bg : MFColors.tile),
                    borderRadius: BorderRadius.circular(17)),
                child: Icon(off ? Icons.lock_rounded : icon,
                    color: off ? MFColors.textSoft : (dark ? MFColors.text : MFColors.textSoft),
                    size: 28),
              ),
              const SizedBox(width: 14),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(title,
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.w900,
                          color: dark
                              ? MFColors.onAccent
                              : off
                                  ? MFColors.textSoft
                                  : MFColors.text)),
                  const SizedBox(height: 2),
                  Text(text,
                      style: TextStyle(
                          fontSize: 13,
                          height: 1.35,
                          color: dark ? MFColors.onAccent : MFColors.textSoft)),
                ]),
              ),
            ]),
          ),
        ),
      ),
    );
  }
}

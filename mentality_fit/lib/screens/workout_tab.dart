import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import '../widgets/exercise_animation.dart';
import 'exercise_screen.dart';
import 'live_coach_screen.dart';

class WorkoutTab extends StatefulWidget {
  const WorkoutTab({super.key});
  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> {
  bool? _home; // null: profildeki tercihe göre

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final today = store.todaySets;
    final home = _home ?? store.body?.trainsAtHome ?? false;
    final list = home ? homeExercises : gymExercises;
    return ListView(
      padding: EdgeInsets.zero,
      children: [
        _Hero(store: store),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: _Week(store: store),
        ),
        const Padding(
          padding: EdgeInsets.fromLTRB(20, 22, 20, 0),
          child: _TogetherCard(),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 12),
          child: Row(children: [
            const Expanded(child: Text('Bugün ne çalışıyoruz?', style: MFText.heading)),
            _PlaceSwitch(home: home, onChanged: (v) => setState(() => _home = v)),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20),
          child: MFCard(
            padding: const EdgeInsets.symmetric(vertical: 6),
            child: Column(children: [
              for (var i = 0; i < list.length; i++) ...[
                if (i > 0) const Divider(height: 1, indent: 92, color: MFColors.line),
                _ExerciseRow(exercise: list[i], store: store),
              ],
            ]),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 26, 20, 10),
          child: Row(children: [
            const Expanded(child: Text('Bugünkü setler', style: MFText.heading)),
            if (today.isNotEmpty)
              Text('${today.length} set', style: MFText.small),
          ]),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          child: today.isEmpty
              ? const MFCard(
                  child: Text(
                      'Yukarıdan bir hareket seç, nasıl yapıldığını izle ve ilk setini kaydet.',
                      style: MFText.muted),
                )
              : MFCard(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Column(children: [
                    for (var i = 0; i < today.length; i++) ...[
                      if (i > 0) const Divider(height: 1, indent: 18, color: MFColors.line),
                      SetTile(set: today[i]),
                    ],
                  ]),
                ),
        ),
      ],
    );
  }
}

class _PlaceSwitch extends StatelessWidget {
  final bool home;
  final ValueChanged<bool> onChanged;
  const _PlaceSwitch({required this.home, required this.onChanged});
  @override
  Widget build(BuildContext context) {
    Widget seg(String label, bool value) {
      final sel = home == value;
      return Semantics(
        button: true,
        selected: sel,
        child: GestureDetector(
          onTap: () => onChanged(value),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
            decoration: BoxDecoration(
              color: sel ? MFColors.ink : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: sel ? MFColors.paper : MFColors.inkSoft)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration:
          BoxDecoration(color: MFColors.paper, borderRadius: BorderRadius.circular(15)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('Salonda', false),
        seg('Evde', true),
      ]),
    );
  }
}

/// "Birlikte yapalım" girişi: kamerayla hareket takibi.
class _TogetherCard extends StatelessWidget {
  const _TogetherCard();
  @override
  Widget build(BuildContext context) {
    return Material(
      color: MFColors.ink,
      borderRadius: BorderRadius.circular(24),
      child: InkWell(
        borderRadius: BorderRadius.circular(24),
        onTap: () => Navigator.of(context)
            .push(MaterialPageRoute(builder: (_) => const LiveCoachScreen())),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 16, 14, 16),
          child: Row(children: [
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                  color: MFColors.blaze, borderRadius: BorderRadius.circular(18)),
              child: const Icon(Icons.videocam_rounded, color: MFColors.paper, size: 30),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Birlikte yapalım',
                    style: TextStyle(
                        color: MFColors.paper, fontSize: 18, fontWeight: FontWeight.w900)),
                SizedBox(height: 2),
                Text('Kamerayı aç, hareketini izleyip doğru tekrarları sayayım.',
                    style: TextStyle(color: MFColors.apricot, fontSize: 13, height: 1.35)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: MFColors.paper),
          ]),
        ),
      ),
    );
  }
}

class _Hero extends StatelessWidget {
  final AppStore store;
  const _Hero({required this.store});
  @override
  Widget build(BuildContext context) {
    final done = store.todaySets.length;
    final goalDone = done >= AppStore.dailyGoalSets;
    return Container(
      decoration: const BoxDecoration(
        color: MFColors.blaze,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 14, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Image.asset('assets/logo.png', width: 40, height: 40, semanticLabel: 'MENTALITY FIT'),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Merhaba ${store.profile.name}',
                style: const TextStyle(
                    color: MFColors.paper, fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          const DemoBadge(onOrange: true),
        ]),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Icon(Icons.local_fire_department_rounded, color: MFColors.cream, size: 64),
          const SizedBox(width: 4),
          Text('${store.streak}',
              style: const TextStyle(
                  color: MFColors.paper,
                  fontSize: 76,
                  height: .9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -3)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('gün\nseri',
                style: const TextStyle(
                    color: MFColors.paper, fontSize: 16, height: 1.1, fontWeight: FontWeight.w800)),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Seviye ${store.level}',
                  style: const TextStyle(
                      color: MFColors.paper, fontSize: 18, fontWeight: FontWeight.w900)),
              Text('${store.xp} XP',
                  style: TextStyle(
                      color: MFColors.paper.withValues(alpha: .8),
                      fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: Text(
                goalDone ? 'Günlük hedef tamam, harika iş!' : 'Günlük hedef: $done / ${AppStore.dailyGoalSets} set',
                style: const TextStyle(color: MFColors.paper, fontWeight: FontWeight.w800)),
          ),
          if (store.isGuest)
            GestureDetector(
              onTap: () => showSaveProgressSheet(context),
              child: Row(children: [
                Icon(Icons.cloud_off_rounded,
                    size: 16, color: MFColors.paper.withValues(alpha: .85)),
                const SizedBox(width: 4),
                Text('Kaydedilmiyor',
                    style: TextStyle(
                        color: MFColors.paper.withValues(alpha: .85),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: MFColors.paper)),
              ]),
            ),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          for (var i = 0; i < AppStore.dailyGoalSets; i++) ...[
            if (i > 0) const SizedBox(width: 6),
            Expanded(
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                height: 12,
                decoration: BoxDecoration(
                  color: i < done ? MFColors.paper : MFColors.ember.withValues(alpha: .45),
                  borderRadius: BorderRadius.circular(6),
                ),
              ),
            ),
          ],
        ]),
      ]),
    );
  }
}

class _Week extends StatelessWidget {
  final AppStore store;
  const _Week({required this.store});
  static const _names = ['Pt', 'Sa', 'Ça', 'Pe', 'Cu', 'Ct', 'Pz'];
  @override
  Widget build(BuildContext context) {
    final days = store.last7Days;
    final now = DateTime.now();
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: List.generate(7, (i) {
        final d = now.subtract(Duration(days: 6 - i));
        final active = days[i];
        final isToday = i == 6;
        return Column(children: [
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: active ? MFColors.blaze : MFColors.paper,
              shape: BoxShape.circle,
              border: isToday && !active ? Border.all(color: MFColors.blaze, width: 2.5) : null,
            ),
            child: active
                ? const Icon(Icons.local_fire_department_rounded, color: MFColors.paper, size: 20)
                : null,
          ),
          const SizedBox(height: 6),
          Text(_names[d.weekday - 1],
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                  color: isToday ? MFColors.ink : MFColors.inkSoft)),
        ]);
      }),
    );
  }
}

class _ExerciseRow extends StatelessWidget {
  final Exercise exercise;
  final AppStore store;
  const _ExerciseRow({required this.exercise, required this.store});
  @override
  Widget build(BuildContext context) {
    final best = store.bestWeight(exercise.id);
    final count = store.todaySets.where((s) => s.exerciseId == exercise.id).length;
    return InkWell(
      onTap: () => Navigator.of(context).push(MaterialPageRoute(
          builder: (_) => ExerciseScreen(exercise: exercise))),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
                color: MFColors.peach, borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.all(4),
            child: ExerciseAnimation(exerciseId: exercise.id, playing: false, strokeScale: 1.15),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(exercise.name,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              const SizedBox(height: 2),
              Text(
                  best > 0 && !exercise.bodyweight
                      ? '${exercise.muscle}, rekor ${fmtKg(best)} kg'
                      : exercise.muscle,
                  style: MFText.muted),
            ]),
          ),
          if (count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                  color: MFColors.blaze, borderRadius: BorderRadius.circular(12)),
              child: Text('$count set',
                  style: const TextStyle(
                      color: MFColors.paper, fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          const SizedBox(width: 4),
          const Icon(Icons.chevron_right_rounded, color: MFColors.inkSoft),
        ]),
      ),
    );
  }
}

class SetTile extends StatelessWidget {
  final WorkoutSet set;
  final bool showName;
  const SetTile({super.key, required this.set, this.showName = true});
  @override
  Widget build(BuildContext context) {
    final e = exerciseById(set.exerciseId);
    final t =
        '${set.at.hour.toString().padLeft(2, '0')}:${set.at.minute.toString().padLeft(2, '0')}';
    final what = e.timed
        ? '${set.reps} sn'
        : e.bodyweight && set.weight == 0
            ? '${set.reps} tekrar'
            : '${fmtKg(set.weight)} kg × ${set.reps}';
    return Padding(
      padding: const EdgeInsets.fromLTRB(18, 10, 6, 10),
      child: Row(children: [
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(showName ? e.name : what,
                style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
            Text(showName ? '$what, saat $t' : 'saat $t', style: MFText.muted),
          ]),
        ),
        const Text('+10 XP',
            style: TextStyle(color: MFColors.blaze, fontWeight: FontWeight.w900)),
        IconButton(
          tooltip: 'Seti sil',
          icon: const Icon(Icons.close_rounded, size: 20, color: MFColors.inkSoft),
          onPressed: () => StoreScope.of(context).removeSet(set),
        ),
      ]),
    );
  }
}

String fmtKg(double w) => w == w.roundToDouble() ? w.toInt().toString() : w.toStringAsFixed(1);

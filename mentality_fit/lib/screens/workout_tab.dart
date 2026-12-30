import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart' show foldTr;
import '../theme.dart';
import '../widgets/common.dart';
import 'compose_screen.dart';
import '../widgets/exercise_animation.dart';
import 'auth_screen.dart';
import 'haftalik_screen.dart';
import 'hareket_ara.dart';
import 'live_coach_screen.dart';
import 'mode_sheet.dart';
import 'today_card.dart';

class WorkoutTab extends StatefulWidget {
  final VoidCallback? onOpenMeals;
  const WorkoutTab({super.key, this.onOpenMeals});
  @override
  State<WorkoutTab> createState() => _WorkoutTabState();
}

class _WorkoutTabState extends State<WorkoutTab> {
  bool? _home; // null: profildeki tercihe göre
  String? _muscle;
  final _search = TextEditingController();

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  List<Exercise> _filter(List<Exercise> all) {
    final words = foldTr(_search.text).split(' ').where((w) => w.isNotEmpty).toList();
    return all.where((e) {
      if (_muscle != null && e.muscle != _muscle) return false;
      if (words.isEmpty) return true;
      final text = foldTr('${e.name} ${e.kind} ${e.muscle} ${e.equipment}');
      return words.every(text.contains);
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final today = store.todaySets;
    final home = _home ?? store.body?.trainsAtHome ?? false;
    final all = home ? homeExercises : gymExercises;
    final muscles = musclesOf(all);
    if (_muscle != null && !muscles.contains(_muscle)) _muscle = null;
    final list = _filter(all);
    Widget box(Widget child, {double top = 0, double bottom = 0}) => SliverToBoxAdapter(
        child: Padding(padding: EdgeInsets.fromLTRB(20, top, 20, bottom), child: child));

    return CustomScrollView(
      keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
      slivers: [
        SliverToBoxAdapter(child: _Hero(store: store)),
        box(
            Material(
              color: MFColors.surface,
              borderRadius: BorderRadius.circular(18),
              child: InkWell(
                borderRadius: BorderRadius.circular(18),
                onTap: () async {
                  final e = await hareketAra(context);
                  if (e != null && context.mounted) await openExercise(context, e);
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
                  child: Row(children: [
                    Icon(Icons.search_rounded, color: MFColors.text),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('${exerciseCatalog.length} hareket içinde ara ya da anlat',
                            style: MFText.body.copyWith(color: MFColors.textSoft))),
                  ]),
                ),
              ),
            ),
            top: 18),
        box(_Week(store: store), top: 22),
        if (store.bugununPlani != null) box(BugununListesi(store: store), top: 22),
        box(TodayCard(onOpenMeals: widget.onOpenMeals), top: 22),
        box(const _TogetherCard(), top: 14),
        if (today.isNotEmpty) ...[
          box(
              Row(children: [
                Expanded(child: Text('Bugünkü setler', style: MFText.heading)),
                TextButton.icon(
                  onPressed: () => shareToMedia(context,
                      tag: 'antrenman',
                      text: 'Bugün çalıştıklarım: '
                          '${{for (final s in today.reversed) exerciseById(s.exerciseId).name}.join(', ')}',
                      stats: [
                        ('Bugünkü antrenman', '${today.length} set'),
                        ('Antrenman serisi', '${store.streak} gün'),
                      ]),
                  icon: const Icon(Icons.share_rounded, size: 18),
                  label: const Text('Medyada paylaş'),
                ),
              ]),
              top: 26,
              bottom: 4),
          box(MFCard(
            padding: const EdgeInsets.symmetric(vertical: 4),
            child: Column(children: [
              for (var i = 0; i < today.length; i++) ...[
                if (i > 0) Divider(height: 1, indent: 18, color: MFColors.line),
                SetTile(set: today[i]),
              ],
            ]),
          )),
        ],
        box(
            Row(children: [
              Expanded(child: Text('Hareketler', style: MFText.heading)),
              _PlaceSwitch(home: home, onChanged: (v) => setState(() => _home = v)),
            ]),
            top: 26,
            bottom: 12),
        box(TextField(
          controller: _search,
          textInputAction: TextInputAction.search,
          onChanged: (_) => setState(() {}),
          decoration: InputDecoration(
            hintText: 'Hareket ara',
            prefixIcon: Icon(Icons.search_rounded, color: MFColors.textSoft),
            suffixIcon: _search.text.isEmpty
                ? null
                : IconButton(
                    tooltip: 'Aramayı temizle',
                    onPressed: () => setState(_search.clear),
                    icon: const Icon(Icons.close_rounded)),
          ),
        )),
        SliverToBoxAdapter(
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 4),
            child: Row(children: [
              for (final m in [null, ...muscles])
                Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(m ?? 'Tümü'),
                    selected: _muscle == m,
                    onSelected: (_) => setState(() => _muscle = m),
                    showCheckmark: false,
                    selectedColor: MFColors.accent,
                    backgroundColor: MFColors.surface,
                    side: BorderSide.none,
                    labelStyle: TextStyle(
                        fontWeight: FontWeight.w800,
                        fontSize: 13,
                        color: _muscle == m ? MFColors.onAccent : MFColors.text),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
                  ),
                ),
            ]),
          ),
        ),
        box(Text('${list.length} hareket', style: MFText.small), top: 4, bottom: 8),
        if (list.isEmpty)
          box(MFCard(
              child: Text('Bu aramaya uyan hareket yok. Diğer listeye ya da başka bir ada bak.',
                  style: MFText.muted))),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 28),
          sliver: SliverList.builder(
            itemCount: list.length,
            itemBuilder: (_, i) => Padding(
              padding: const EdgeInsets.only(bottom: 8),
              child: Material(
                color: MFColors.surface,
                borderRadius: BorderRadius.circular(20),
                clipBehavior: Clip.antiAlias,
                child: _ExerciseRow(exercise: list[i], store: store),
              ),
            ),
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
              color: sel ? MFColors.accent : Colors.transparent,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(label,
                style: TextStyle(
                    fontWeight: FontWeight.w800,
                    fontSize: 13,
                    color: sel ? MFColors.onAccent : MFColors.textSoft)),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration:
          BoxDecoration(color: MFColors.surface, borderRadius: BorderRadius.circular(15)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        seg('Ev', true),
        seg('Salon', false),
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
      color: MFColors.accent,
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
                  color: MFColors.bg, borderRadius: BorderRadius.circular(18)),
              child: Icon(Icons.videocam_rounded, color: MFColors.text, size: 30),
            ),
            const SizedBox(width: 14),
            const Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Birlikte yapalım',
                    style: TextStyle(
                        color: MFColors.onAccent, fontSize: 18, fontWeight: FontWeight.w900)),
                SizedBox(height: 2),
                Text('Kamerayı aç, hareketini izleyip doğru tekrarları sayayım.',
                    style: TextStyle(color: MFColors.onAccent, fontSize: 13, height: 1.35)),
              ]),
            ),
            const Icon(Icons.chevron_right_rounded, color: MFColors.onAccent),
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
        color: MFColors.accent,
        borderRadius: BorderRadius.vertical(bottom: Radius.circular(34)),
      ),
      padding: EdgeInsets.fromLTRB(22, MediaQuery.paddingOf(context).top + 14, 22, 24),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Container(
            width: 42,
            height: 42,
            padding: const EdgeInsets.all(4),
            decoration:
                BoxDecoration(color: MFColors.bg, borderRadius: BorderRadius.circular(13)),
            child: const MFLogo(),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: Text('Merhaba ${store.profile.name}',
                style: const TextStyle(
                    color: MFColors.onAccent, fontSize: 17, fontWeight: FontWeight.w700)),
          ),
          const DemoBadge(onAccent: true),
        ]),
        const SizedBox(height: 18),
        Row(crossAxisAlignment: CrossAxisAlignment.end, children: [
          const Icon(Icons.local_fire_department_rounded, color: MFColors.onAccent, size: 64),
          const SizedBox(width: 4),
          Text('${store.streak}',
              style: const TextStyle(
                  color: MFColors.onAccent,
                  fontSize: 76,
                  height: .9,
                  fontWeight: FontWeight.w900,
                  letterSpacing: -3)),
          const SizedBox(width: 10),
          Padding(
            padding: const EdgeInsets.only(bottom: 8),
            child: Text('gün\nseri',
                style: const TextStyle(
                    color: MFColors.onAccent, fontSize: 16, height: 1.1, fontWeight: FontWeight.w800)),
          ),
          const Spacer(),
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Text('Seviye ${store.level}',
                  style: const TextStyle(
                      color: MFColors.onAccent, fontSize: 18, fontWeight: FontWeight.w900)),
              Text('${store.xp} XP',
                  style: TextStyle(
                      color: MFColors.onAccent.withValues(alpha: .8),
                      fontWeight: FontWeight.w700)),
            ]),
          ),
        ]),
        const SizedBox(height: 20),
        Row(children: [
          Expanded(
            child: Text(
                goalDone ? 'Günlük hedef tamam, harika iş!' : 'Günlük hedef: $done / ${AppStore.dailyGoalSets} set',
                style: const TextStyle(color: MFColors.onAccent, fontWeight: FontWeight.w800)),
          ),
          if (store.isGuest)
            GestureDetector(
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<void>(builder: (_) => const AuthScreen())),
              child: Row(children: [
                Icon(Icons.person_add_alt_1_rounded,
                    size: 16, color: MFColors.onAccent.withValues(alpha: .85)),
                const SizedBox(width: 4),
                Text('Hesap aç',
                    style: TextStyle(
                        color: MFColors.onAccent.withValues(alpha: .85),
                        fontSize: 12,
                        fontWeight: FontWeight.w700,
                        decoration: TextDecoration.underline,
                        decorationColor: MFColors.onAccent)),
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
                  color: i < done ? MFColors.onAccent : Colors.black.withValues(alpha: .35),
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
              color: active ? MFColors.accent : MFColors.surface,
              shape: BoxShape.circle,
              border: isToday && !active ? Border.all(color: MFColors.bright, width: 2.5) : null,
            ),
            child: active
                ? const Icon(Icons.local_fire_department_rounded, color: MFColors.onAccent, size: 20)
                : null,
          ),
          const SizedBox(height: 6),
          Text(_names[d.weekday - 1],
              style: TextStyle(
                  fontSize: 12,
                  fontWeight: isToday ? FontWeight.w900 : FontWeight.w600,
                  color: isToday ? MFColors.text : MFColors.textSoft)),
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
      onTap: () => openExercise(context, exercise),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        child: Row(children: [
          Container(
            width: 62,
            height: 62,
            decoration: BoxDecoration(
                color: MFColors.tile, borderRadius: BorderRadius.circular(16)),
            padding: const EdgeInsets.all(4),
            child: ExerciseAnimation(exerciseId: exercise.id, playing: false),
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
                      : [exercise.muscle, if (exercise.kind != exercise.name) exercise.kind]
                          .join(', '),
                  style: MFText.muted),
            ]),
          ),
          if (count > 0)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
              decoration: BoxDecoration(
                  color: MFColors.accent, borderRadius: BorderRadius.circular(12)),
              child: Text('$count set',
                  style: const TextStyle(
                      color: MFColors.onAccent, fontSize: 12, fontWeight: FontWeight.w800)),
            ),
          const SizedBox(width: 4),
          Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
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
    final what = e.timed || set.sure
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
        Text('+10 XP',
            style: TextStyle(color: MFColors.text, fontWeight: FontWeight.w900)),
        IconButton(
          tooltip: 'Seti sil',
          icon: Icon(Icons.close_rounded, size: 20, color: MFColors.textSoft),
          onPressed: () => StoreScope.of(context).removeSet(set),
        ),
      ]),
    );
  }
}

String fmtKg(double w) => w == w.roundToDouble() ? w.toInt().toString() : w.toStringAsFixed(1);

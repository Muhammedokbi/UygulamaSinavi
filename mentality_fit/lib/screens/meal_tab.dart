import 'package:material_ui/material_ui.dart';

import '../data/future_services.dart';
import '../theme.dart';
import '../widgets/common.dart';

const mealPlansLocked = true;

class MealTab extends StatelessWidget {
  const MealTab({super.key});
  @override
  Widget build(BuildContext context) {
    const body = _MealBody();
    if (!mealPlansLocked) return body;
    return const ComingSoonOverlay(
      icon: Icons.restaurant,
      title: 'Yemek programları',
      description:
          'Hedefine uygun günlük öğün planları, kalori ve protein takibi yakında burada olacak.',
      child: body,
    );
  }
}

class _MealBody extends StatelessWidget {
  const _MealBody();
  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: FutureBuilder<List<Meal>>(
        future: DemoMealPlanService().dailyPlan(goal: 'Kas kazanmak', targetKcal: 2200),
        builder: (context, snap) {
          final meals = snap.data ?? const <Meal>[];
          final kcal = meals.fold(0, (s, m) => s + m.kcal);
          final protein = meals.fold(0, (s, m) => s + m.protein);
          return ListView(padding: const EdgeInsets.fromLTRB(20, 12, 20, 24), children: [
            const Text('Yemek Programı',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w900, color: MFColors.ink)),
            const SizedBox(height: 16),
            MFCard(
              color: MFColors.orange,
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                _Macro('$kcal', 'kcal'),
                _Macro('${protein}g', 'protein'),
                _Macro('${meals.length}', 'öğün'),
              ]),
            ),
            const SizedBox(height: 14),
            for (final m in meals)
              Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: MFCard(
                  child: Row(children: [
                    Expanded(
                      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                        Text(m.slot,
                            style: const TextStyle(
                                color: MFColors.orange, fontWeight: FontWeight.w800)),
                        Text(m.name, style: const TextStyle(fontWeight: FontWeight.w700)),
                      ]),
                    ),
                    Text('${m.kcal} kcal'),
                  ]),
                ),
              ),
          ]);
        },
      ),
    );
  }
}

class _Macro extends StatelessWidget {
  final String value;
  final String label;
  const _Macro(this.value, this.label);
  @override
  Widget build(BuildContext context) => Column(children: [
        Text(value,
            style: const TextStyle(
                color: MFColors.white, fontSize: 22, fontWeight: FontWeight.w900)),
        Text(label, style: const TextStyle(color: MFColors.white)),
      ]);
}

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'compose_screen.dart';
import 'workout_tab.dart' show fmtKg;

/// Günün özeti: su, yemek (Yemek bölümünden gelir) ve kilo.
class TodayCard extends StatelessWidget {
  final VoidCallback? onOpenMeals;
  const TodayCard({super.key, this.onOpenMeals});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final t = store.targets;
    final change = store.weightChange;
    return MFCard(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(children: [
        _Row(
          icon: Icons.water_drop_rounded,
          title: 'Su',
          value: '${store.waterToday} / ${store.waterGoal} bardak',
          progress: store.waterToday / store.waterGoal,
          trailing: Row(mainAxisSize: MainAxisSize.min, children: [
            if (store.waterToday > 0)
              IconButton(
                  tooltip: 'Bir bardak geri al',
                  onPressed: () => store.addWater(-1),
                  icon: Icon(Icons.remove_rounded, color: MFColors.textSoft)),
            IconButton.filled(
                tooltip: 'Bir bardak su ekle',
                style: IconButton.styleFrom(backgroundColor: MFColors.accent),
                onPressed: () => store.addWater(1),
                icon: const Icon(Icons.add_rounded, color: MFColors.onAccent)),
          ]),
        ),
        Divider(height: 1, indent: 64, color: MFColors.line),
        _Row(
          icon: Icons.restaurant_rounded,
          title: 'Yemek',
          value: t == null
              ? '${store.kcalToday} kcal'
              : '${store.kcalToday} / ${t.calories} kcal, ${store.proteinToday} / ${t.proteinGrams} g protein',
          progress: t == null ? 0 : store.kcalToday / t.calories,
          onTap: store.todayMeals.isEmpty ? onOpenMeals : () => _meals(context),
          trailing: Padding(
            padding: EdgeInsets.all(12),
            child: Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
          ),
        ),
        if (store.body != null) ...[
          Divider(height: 1, indent: 64, color: MFColors.line),
          _Row(
            icon: Icons.monitor_weight_rounded,
            title: 'Kilo',
            value: change == 0
                ? '${fmtKg(store.body!.weightKg)} kg'
                : '${fmtKg(store.body!.weightKg)} kg, başlangıçtan beri '
                    '${change > 0 ? '+' : '−'}${fmtKg(change.abs())} kg',
            onTap: () => askWeight(context),
            trailing: Padding(
              padding: EdgeInsets.all(12),
              child: Icon(Icons.edit_rounded, size: 20, color: MFColors.textSoft),
            ),
          ),
        ],
      ]),
    );
  }

  Future<void> _meals(BuildContext context) => showModalBottomSheet<void>(
        context: context,
        backgroundColor: MFColors.bg,
        showDragHandle: true,
        builder: (ctx) {
          final store = StoreScope.of(ctx);
          final meals = store.todayMeals;
          return SafeArea(
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
              children: [
                Text('Bugün yenenler', style: MFText.title),
                const SizedBox(height: 10),
                if (meals.isEmpty) Text('Bugün için kayıt yok.', style: MFText.muted),
                for (final m in meals)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(m.name, style: const TextStyle(fontWeight: FontWeight.w800)),
                    subtitle: Text('${m.kcal} kcal, ${m.protein} g protein'),
                    trailing: IconButton(
                        tooltip: '${m.name} kaydını sil',
                        onPressed: () => store.removeMeal(m),
                        icon: const Icon(Icons.close_rounded)),
                  ),
                if (meals.isNotEmpty)
                  TextButton.icon(
                    onPressed: () {
                      Navigator.pop(ctx);
                      shareToMedia(context,
                          tag: 'yemek',
                          text: 'Bugün yediklerim: ${meals.map((m) => m.name).join(', ')}',
                          stats: [
                            ('Bugünkü kalori', '${store.kcalToday} kcal'),
                            ('Bugünkü protein', '${store.proteinToday} g'),
                          ]);
                    },
                    icon: const Icon(Icons.share_rounded, size: 18),
                    label: const Text('Bugün yenenleri medyada paylaş'),
                  ),
                const SizedBox(height: 12),
                FilledButton(
                    onPressed: () {
                      Navigator.pop(ctx);
                      onOpenMeals?.call();
                    },
                    child: const Text('Tariflerden ekle')),
              ],
            ),
          );
        },
      );
}

/// Güncel kiloyu sorar ve geçmişe ekler.
Future<void> askWeight(BuildContext context) async {
  final store = StoreScope.of(context);
  final kg = await showDialog<double>(
      context: context, builder: (_) => _WeightDialog(store.body!.weightKg));
  if (kg != null) await store.addWeight(kg);
}

class _WeightDialog extends StatefulWidget {
  final double current;
  const _WeightDialog(this.current);
  @override
  State<_WeightDialog> createState() => _WeightDialogState();
}

class _WeightDialogState extends State<_WeightDialog> {
  late final _text = TextEditingController(text: fmtKg(widget.current).replaceAll('.', ','));
  String? _error;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  void _save() {
    final v = double.tryParse(_text.text.trim().replaceAll(',', '.'));
    if (v == null || v < 30 || v > 250) {
      setState(() => _error = '30–250 arası bir sayı gir');
    } else {
      Navigator.pop(context, v);
    }
  }

  @override
  Widget build(BuildContext context) => AlertDialog(
        backgroundColor: MFColors.bg,
        title: const Text('Bugünkü kilo'),
        content: TextField(
          controller: _text,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: [FilteringTextInputFormatter.allow(RegExp('[0-9.,]'))],
          decoration: InputDecoration(labelText: 'Kilo', suffixText: 'kg', errorText: _error),
          onSubmitted: (_) => _save(),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
          TextButton(onPressed: _save, child: const Text('Kaydet')),
        ],
      );
}

class _Row extends StatelessWidget {
  final IconData icon;
  final String title;
  final String value;
  final double? progress;
  final Widget trailing;
  final VoidCallback? onTap;
  const _Row(
      {required this.icon,
      required this.title,
      required this.value,
      this.progress,
      required this.trailing,
      this.onTap});
  @override
  Widget build(BuildContext context) => InkWell(
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(18, 10, 8, 10),
          child: Row(children: [
            Icon(icon, color: MFColors.bright, size: 28),
            const SizedBox(width: 16),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(title, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                Text(value, style: MFText.muted),
                if (progress != null) ...[
                  const SizedBox(height: 7),
                  LinearProgressIndicator(
                    value: progress!.clamp(0.0, 1.0),
                    minHeight: 7,
                    borderRadius: BorderRadius.circular(4),
                    backgroundColor: MFColors.tile,
                    color: MFColors.bright,
                  ),
                ],
              ]),
            ),
            const SizedBox(width: 8),
            trailing,
          ]),
        ),
      );
}

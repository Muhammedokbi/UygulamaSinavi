import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'workout_tab.dart' show fmtKg;

/// Ana ekrana yapıştırılabilen widget'lar ve su hatırlatıcısı.
class WidgetGallery extends StatelessWidget {
  const WidgetGallery({super.key});

  static Future<void> _pin(BuildContext context, String which) async {
    var ok = false;
    try {
      ok = await const MethodChannel('mentality_fit/widget').invokeMethod<bool>('pin', which) ??
          false;
    } catch (_) {}
    if (!ok && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Ana ekrana basılı tut, Widget\'lar menüsünden MENTALITY FIT\'i seç.')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = StoreScope.of(context);
    final t = s.targets;
    final bugun = s.bugununPlani;
    final items = [
      ('plan', Icons.checklist_rounded, 'Bugünün listesi',
          bugun == null ? 'Liste hazırlanmadı' : bugun.odak ?? 'Dinlenme günü',
          'Koçun bugün için hazırladığı setler. Yapılanlar işaretlenir.'),
      ('day', Icons.donut_large_rounded, 'Günün özeti',
          '${s.todaySets.length} set, ${s.waterToday} bardak, ${s.kcalToday} kcal',
          'Set, su ve kalori üç halkada dolar.'),
      ('pet', Icons.pets_rounded, 'Ejderhan', 'Seviye ${s.level}',
          'Ejderha, üstündeki eşyalarla ana ekranda durur.'),
      ('calendar', Icons.grid_view_rounded, 'Antrenman takvimi', 'Son beş hafta',
          'Antrenman yapılan günler kırmızı olur.'),
      ('water', Icons.water_drop_rounded, 'Su', '${s.waterToday} / ${s.waterGoal} bardak',
          'Üstündeki düğmeyle uygulamayı açmadan su ekler.'),
      ('week', Icons.calendar_month_rounded, 'Bu hafta', '${s.weekWorkouts} antrenman',
          'Bu hafta kaç gün antrenman yapıldığını gösterir.'),
      ('streak', Icons.local_fire_department_rounded, 'Seri', '${s.streak} gün',
          'Seri, seviye ve günlük set hedefi.'),
      ('meal', Icons.restaurant_rounded, 'Yemek',
          t == null ? '${s.kcalToday} kcal' : '${s.kcalToday} / ${t.calories} kcal',
          'Günün kalorisi ve proteini.'),
      ('protein', Icons.egg_alt_rounded, 'Protein',
          t == null ? '${s.proteinToday} g' : '${s.proteinToday} / ${t.proteinGrams} g',
          'Günün proteini ve hedefe kalan.'),
      ('weight', Icons.monitor_weight_rounded, 'Kilo',
          s.body == null ? 'Kilo girilmedi' : '${fmtKg(s.body!.weightKg)} kg',
          'Son kilo ve başlangıçtan beri değişim.'),
    ];
    return Scaffold(
      appBar: AppBar(
          title: const Text('Ana ekran widget\'ları'), backgroundColor: MFColors.bg),
      body: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 28), children: [
        MFCard(
          padding: EdgeInsets.zero,
          child: SwitchListTile(
            value: s.waterReminder,
            activeTrackColor: MFColors.accent,
            activeThumbColor: MFColors.onAccent,
            secondary: const Icon(Icons.notifications_active_rounded, color: MFColors.bright),
            title: const Text('Su içme hatırlatıcısı',
                style: TextStyle(fontWeight: FontWeight.w800)),
            subtitle: const Text(
                '09.00 ile 22.00 arasında yaklaşık iki saatte bir. Günlük su hedefi dolunca susar.'),
            onChanged: (v) async {
              final ok = await s.setWaterReminder(v);
              if (!ok && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
                    content: Text('Hatırlatıcı için telefon ayarlarından bildirim izni ver.')));
              }
            },
          ),
        ),
        const SizedBox(height: 16),
        for (final (id, icon, title, value, text) in items) ...[
          MFCard(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Icon(icon, color: MFColors.bright, size: 30),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(title, style: MFText.heading),
                    Text(value, style: MFText.muted),
                  ]),
                ),
                TextButton(
                  onPressed: () => _pin(context, id),
                  style: TextButton.styleFrom(
                      backgroundColor: MFColors.tile, foregroundColor: MFColors.textSoft),
                  child: const Text('Ekle', style: TextStyle(fontWeight: FontWeight.w900)),
                ),
              ]),
              const SizedBox(height: 8),
              Text(text, style: MFText.muted),
            ]),
          ),
          const SizedBox(height: 12),
        ],
      ]),
    );
  }
}

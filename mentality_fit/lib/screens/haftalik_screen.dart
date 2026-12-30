import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../koc/haftalik.dart';
import '../koc/oneri.dart' show agriBolgesi;
import '../theme.dart';
import '../widgets/common.dart';
import 'mode_sheet.dart';

Future<void> haftalikListeyiAc(BuildContext context) => Navigator.of(context, rootNavigator: true)
    .push(MaterialPageRoute<void>(builder: (_) => const HaftalikScreen()));

/// Bu haftanın set listesi. Kayıtlar değiştikçe kendini yeniler.
class HaftalikScreen extends StatelessWidget {
  const HaftalikScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final plan = store.haftalik;
    final bugun = DateTime.now().weekday - 1;
    return Scaffold(
      appBar: AppBar(title: const Text('Haftalık listem'), backgroundColor: MFColors.bg),
      body: plan == null
          ? Padding(
              padding: const EdgeInsets.all(20),
              child: Text(
                  'Liste boyuna, kilona ve hedefine göre hazırlanır. Önce Sen bölümünde bilgilerini gir.',
                  style: MFText.body),
            )
          : ListView(padding: const EdgeInsets.fromLTRB(20, 4, 20, 28), children: [
              Text(
                  'Setlerini girdikçe kendini günceller: kaçan gün ileri kayar, '
                  'tekrarlar ve ağırlık son antrenmanına göre artar.',
                  style: MFText.muted),
              for (final a in store.agrilar) ...[
                const SizedBox(height: 14),
                MFCard(
                  child: Row(children: [
                    const Icon(Icons.healing_rounded, color: MFColors.bright),
                    const SizedBox(width: 12),
                    Expanded(
                        child: Text('${agriBolgesi(a)!.ad} ağrıdığı için onu zorlayan hareketler çıkarıldı.',
                            style: MFText.body)),
                    TextButton(
                        onPressed: () => store.agriYaz(gecen: {a}), child: const Text('Geçti')),
                  ]),
                ),
              ],
              for (final (i, g) in plan.indexed) ...[
                const SizedBox(height: 18),
                Row(children: [
                  Expanded(
                    child: Text(
                        '${planGunAdlari[i]}${i == bugun ? ', bugün' : ''}',
                        style: MFText.heading),
                  ),
                  Text(
                      g.odak ??
                          (g.yapilanSet > 0
                              ? '${g.yapilanSet} set yapıldı'
                              : i < bugun
                                  ? 'Set girilmedi'
                                  : 'Dinlenme'),
                      style: MFText.muted),
                ]),
                if (g.hareketler.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  _GunKarti(g),
                ] else if (g.yapilan.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(
                      g.yapilan.entries
                          .map((e) => '${exerciseById(e.key).name} ${e.value} set')
                          .join(', '),
                      style: MFText.body),
                ],
              ],
            ]),
    );
  }
}

class _GunKarti extends StatelessWidget {
  final PlanGunu gun;
  const _GunKarti(this.gun);

  @override
  Widget build(BuildContext context) => MFCard(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Column(children: [
          for (final (i, h) in gun.hareketler.indexed) ...[
            if (i > 0) Divider(height: 1, indent: 58, color: MFColors.line),
            InkWell(
              onTap: () => openExercise(context, h.hareket),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(18, 12, 10, 12),
                child: Row(children: [
                  Icon(gun.bitti(h) ? Icons.check_circle_rounded : Icons.circle_outlined,
                      color: gun.bitti(h) ? MFColors.bright : MFColors.textSoft, size: 26),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      Text(h.hareket.name,
                          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
                      Text(
                          (gun.yapilan[h.hareket.id] ?? 0) > 0 && !gun.bitti(h)
                              ? '${h.recete}, ${gun.yapilan[h.hareket.id]} seti tamam'
                              : h.recete,
                          style: MFText.muted),
                    ]),
                  ),
                  Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
                ]),
              ),
            ),
          ],
        ]),
      );
}

/// Antrenman bölümündeki "Bugünkü listem".
class BugununListesi extends StatelessWidget {
  final AppStore store;
  const BugununListesi({super.key, required this.store});

  @override
  Widget build(BuildContext context) {
    final g = store.bugununPlani!;
    return Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
      Row(children: [
        Expanded(
          child: Text(g.odak == null ? 'Bugün dinlenme günü' : 'Bugün: ${g.odak!.toLowerCase()}',
              style: MFText.heading),
        ),
        TextButton(
            onPressed: () => haftalikListeyiAc(context), child: const Text('Haftalık liste')),
      ]),
      const SizedBox(height: 4),
      if (g.hareketler.isEmpty)
        Text('Hafif bir yürüyüş ya da esneme yeter.', style: MFText.muted)
      else
        _GunKarti(g),
    ]);
  }
}

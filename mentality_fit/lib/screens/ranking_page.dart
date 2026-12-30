import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'post_card.dart' show StatStrip;
import 'workout_tab.dart' show fmtKg;

/// Listeye girmek için onay ister; onaylanırsa ülkeyi kaydeder.
Future<void> askRankingConsent(BuildContext context) async {
  final store = StoreScope.of(context);
  final code = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: MFColors.bg,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => const _ConsentSheet(),
  );
  if (code != null) await store.setListCountry(code);
}

/// Sıralama listesi. Ülke, boy, kilo ve seriler dışında bilgi göstermez.
class RankingPage extends StatelessWidget {
  const RankingPage({super.key});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final code = store.listCountry;
    if (code == null) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(20, 28, 20, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Icon(Icons.leaderboard_rounded, size: 44, color: MFColors.bright),
          const SizedBox(height: 16),
          Text('Listede değilsin', style: MFText.title),
          const SizedBox(height: 8),
          Text('Listede görünmek için hangi bilgilerin paylaşılacağını onaylaman gerekiyor.',
              style: MFText.body),
          const SizedBox(height: 20),
          FilledButton(
              onPressed: () => askRankingConsent(context),
              child: const Text('Bilgileri gör ve katıl')),
        ]),
      );
    }
    final body = store.body!;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Container(
        padding: const EdgeInsets.fromLTRB(16, 18, 16, 18),
        decoration: BoxDecoration(
            color: MFColors.surface, border: Border(bottom: BorderSide(color: MFColors.line))),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            const SizedBox(
              width: 34,
              child: Text('1',
                  style: TextStyle(
                      color: MFColors.bright, fontSize: 30, fontWeight: FontWeight.w900)),
            ),
            const Avatar(size: 48),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Sen', style: MFText.heading),
                Text('${flagOf(code)} ${countries[code]}', style: MFText.body),
                Text('${body.heightCm} cm, ${fmtKg(body.weightKg)} kg', style: MFText.muted),
              ]),
            ),
          ]),
          const SizedBox(height: 14),
          Padding(
            padding: const EdgeInsets.only(left: 34),
            child: StatStrip(stats: [
              ('Antrenman serisi', '${store.streak} gün'),
              ('Su serisi', '${store.waterStreak} gün'),
            ]),
          ),
        ]),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Text(
            'Listede şimdilik yalnızca sen varsın. Başka sporcular, liste internete açıldığında '
            'burada sıralanacak.\n\n'
            'Su serisi, günlük su hedefini (${store.waterGoal} bardak) arka arkaya tutturduğun '
            'gün sayısıdır.',
            style: MFText.muted),
      ),
      Padding(
        padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
        child: Wrap(children: [
          TextButton.icon(
            onPressed: () async {
              final c = await askCountry(context);
              if (c != null) await store.setListCountry(c);
            },
            icon: const Icon(Icons.public_rounded),
            label: const Text('Ülkeyi değiştir'),
          ),
          TextButton.icon(
            onPressed: () => store.setListCountry(null),
            icon: const Icon(Icons.logout_rounded),
            label: const Text('Listeden çık'),
          ),
        ]),
      ),
    ]);
  }
}

/// "Emin misin?" sorusu: listeye giren her bilgi değeriyle yazar.
class _ConsentSheet extends StatefulWidget {
  const _ConsentSheet();
  @override
  State<_ConsentSheet> createState() => _ConsentSheetState();
}

class _ConsentSheetState extends State<_ConsentSheet> {
  String? _code;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final body = store.body!;
    Widget row(IconData icon, String label, String value) => Padding(
          padding: const EdgeInsets.symmetric(vertical: 10),
          child: Row(children: [
            Icon(icon, color: MFColors.bright),
            const SizedBox(width: 14),
            Expanded(child: Text(label, style: MFText.body)),
            Text(value, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
          ]),
        );
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 16),
        child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Listede görünmek istediğinden emin misin?', style: MFText.title),
              const SizedBox(height: 10),
              Text('Listede yalnızca şunlar görünür:', style: MFText.body),
              const SizedBox(height: 8),
              MFCard(
                padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
                child: Column(children: [
                  InkWell(
                    onTap: () async {
                      final c = await askCountry(context);
                      if (c != null && mounted) setState(() => _code = c);
                    },
                    child: Padding(
                      padding: const EdgeInsets.symmetric(vertical: 12),
                      child: Row(children: [
                        const Icon(Icons.public_rounded, color: MFColors.bright),
                        const SizedBox(width: 14),
                        Text('Ülke', style: MFText.body),
                        const SizedBox(width: 14),
                        Expanded(
                          child: Text(
                              _code == null ? 'Seç' : '${flagOf(_code!)} ${countries[_code]}',
                              textAlign: TextAlign.end,
                              style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                        ),
                        const Icon(Icons.chevron_right_rounded),
                      ]),
                    ),
                  ),
                  row(Icons.height_rounded, 'Boy', '${body.heightCm} cm'),
                  row(Icons.monitor_weight_rounded, 'Kilo', '${fmtKg(body.weightKg)} kg'),
                  row(Icons.local_fire_department_rounded, 'Antrenman serisi',
                      '${store.streak} gün'),
                  row(Icons.water_drop_rounded, 'Su serisi', '${store.waterStreak} gün'),
                ]),
              ),
              const SizedBox(height: 14),
              Text('Adın, fotoğrafın, yaşın ve diğer bilgilerin listeye girmez.',
                  style: MFText.body),
              const SizedBox(height: 6),
              Text(
                  'Liste şimdilik yalnızca bu telefonda, hiçbir yere gönderilmez. '
                  'İnternete açılırsa yeniden sorulur.',
                  style: MFText.muted),
              const SizedBox(height: 18),
              FilledButton(
                onPressed: _code == null ? null : () => Navigator.pop(context, _code),
                child: Text(_code == null ? 'Önce ülkeni seç' : 'Evet, listede görün'),
              ),
              Center(
                child: TextButton(
                    onPressed: () => Navigator.pop(context), child: const Text('Vazgeç')),
              ),
            ]),
      ),
    );
  }
}

/// Aranabilir ülke listesi; seçilen ülkenin kodu döner.
Future<String?> askCountry(BuildContext context) => Navigator.of(context)
    .push<String>(MaterialPageRoute(builder: (_) => const _CountryScreen()));

class _CountryScreen extends StatefulWidget {
  const _CountryScreen();
  @override
  State<_CountryScreen> createState() => _CountryScreenState();
}

class _CountryScreenState extends State<_CountryScreen> {
  String _query = '';
  @override
  Widget build(BuildContext context) {
    final hits = countries.entries.where((e) => foldTr(e.value).contains(_query)).toList();
    return Scaffold(
      appBar: AppBar(backgroundColor: MFColors.bg, title: const Text('Ülkeni seç')),
      body: Column(children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(20, 4, 20, 8),
          child: TextField(
            onChanged: (v) => setState(() => _query = foldTr(v)),
            decoration: const InputDecoration(
                hintText: 'Ülke ara', prefixIcon: Icon(Icons.search_rounded)),
          ),
        ),
        Expanded(
          child: hits.isEmpty
              ? Center(child: Text('Bu adla ülke bulunamadı.', style: MFText.muted))
              : ListView.builder(
                  itemCount: hits.length,
                  itemBuilder: (_, i) => ListTile(
                    leading: Text(flagOf(hits[i].key), style: const TextStyle(fontSize: 24)),
                    title: Text(hits[i].value),
                    onTap: () => Navigator.pop(context, hits[i].key),
                  ),
                ),
        ),
      ]),
    );
  }
}

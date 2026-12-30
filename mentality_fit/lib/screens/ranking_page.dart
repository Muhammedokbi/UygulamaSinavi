import 'package:material_ui/material_ui.dart';

import '../data/ornekler.dart' show ornekSiralama;
import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'media_profile_screen.dart' show FeedTabs;
import 'ornek_ekranlari.dart' show OrnekEtiketi;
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

typedef _Sira = ({String ulke, int boy, String kilo, int spor, int su, bool ben});

/// Sıralama listesi. Ülke, boy, kilo ve seriler dışında bilgi göstermez.
class RankingPage extends StatefulWidget {
  const RankingPage({super.key});
  @override
  State<RankingPage> createState() => _RankingPageState();
}

class _RankingPageState extends State<RankingPage> {
  bool _su = false;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final code = store.listCountry;
    final body = store.body;
    int seri(_Sira s) => _su ? s.su : s.spor;
    final liste = <_Sira>[
      if (code != null && body != null)
        (
          ulke: code,
          boy: body.heightCm,
          kilo: fmtKg(body.weightKg),
          spor: store.streak,
          su: store.waterStreak,
          ben: true
        ),
      if (store.ornekGoster)
        for (final (u, b, k, s, w) in ornekSiralama)
          (ulke: u, boy: b, kilo: '$k', spor: s, su: w, ben: false),
    ];
    // Eşitlikte kendi satırı önde kalsın diye sıralama kararlı yapılır.
    final sirali = [
      for (final e in liste.indexed.toList()
        ..sort((x, y) {
          final f = seri(y.$2).compareTo(seri(x.$2));
          return f != 0 ? f : x.$1.compareTo(y.$1);
        }))
        e.$2
    ];
    final benimSira = sirali.indexWhere((s) => s.ben);
    final kursu = sirali.length >= 4;
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      FeedTabs(
          labels: const ['Antrenman serisi', 'Su serisi'],
          index: _su ? 1 : 0,
          onTap: (i) => setState(() => _su = i == 1)),
      if (benimSira >= 0)
        _satir(benimSira + 1, sirali[benimSira], seri(sirali[benimSira]), ustte: true)
      else
        Container(
          color: MFColors.surface,
          padding: const EdgeInsets.fromLTRB(16, 16, 16, 16),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text('Listede değilsin', style: MFText.heading),
            const SizedBox(height: 4),
            Text('Görünmek için hangi bilgilerin paylaşılacağını onayla.', style: MFText.body),
            const SizedBox(height: 12),
            FilledButton(
                style: FilledButton.styleFrom(minimumSize: const Size.fromHeight(48)),
                onPressed: () => askRankingConsent(context),
                child: const Text('Bilgileri gör ve katıl')),
          ]),
        ),
      if (store.ornekGoster)
        const Padding(padding: EdgeInsets.fromLTRB(16, 10, 16, 0), child: OrnekEtiketi()),
      if (kursu)
        _Kursu([for (final s in sirali.take(3)) (s.ben ? 'Sen' : countries[s.ulke]!, s.ulke, seri(s), s.ben)]),
      for (final (i, s) in sirali.indexed)
        if (!(kursu && i < 3) && !(s.ben && sirali.length == 1)) _satir(i + 1, s, seri(s)),
      Padding(
        padding: const EdgeInsets.fromLTRB(16, 16, 16, 0),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          if (store.ornekGoster)
            Text('Senin dışındaki satırlar örnektir. Gerçek sporcular, liste internete açıldığında '
                'burada sıralanacak.', style: MFText.muted)
          else
            Text('Listede şimdilik yalnızca sen olabilirsin. Başka sporcular, liste internete '
                'açıldığında burada sıralanacak.', style: MFText.muted),
          const SizedBox(height: 10),
          Text('Su serisi, günlük su hedefini (${store.waterGoal} bardak) arka arkaya tutturduğun '
              'gün sayısıdır.', style: MFText.muted),
        ]),
      ),
      if (code != null)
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

  Widget _satir(int sira, _Sira s, int gun, {bool ustte = false}) => Container(
        color: ustte || s.ben ? MFColors.surface : null,
        padding: const EdgeInsets.fromLTRB(16, 11, 16, 11),
        child: Row(children: [
          SizedBox(
            width: 34,
            child: Text('$sira',
                style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w900,
                    color: s.ben ? MFColors.bright : MFColors.textSoft)),
          ),
          s.ben ? const Avatar(size: 42) : _Bayrak(s.ulke, 42),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(s.ben ? 'Sen' : countries[s.ulke]!,
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800)),
              Text('${s.ben ? '${flagOf(s.ulke)} ' : ''}${s.boy} cm, ${s.kilo} kg',
                  style: MFText.muted),
            ]),
          ),
          const SizedBox(width: 10),
          Text('$gun gün', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w900)),
        ]),
      );
}

class _Bayrak extends StatelessWidget {
  final String ulke;
  final double boy;
  const _Bayrak(this.ulke, this.boy);
  @override
  Widget build(BuildContext context) => Container(
        width: boy,
        height: boy,
        alignment: Alignment.center,
        decoration: BoxDecoration(color: MFColors.tile, shape: BoxShape.circle),
        child: Text(flagOf(ulke), style: TextStyle(fontSize: boy * .5)),
      );
}

/// İlk üç: ortada birinci, solunda ikinci, sağında üçüncü.
class _Kursu extends StatelessWidget {
  final List<(String, String, int, bool)> ilkUc;
  const _Kursu(this.ilkUc);
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
        child: Row(crossAxisAlignment: CrossAxisAlignment.end, spacing: 8, children: [
          for (final i in const [1, 0, 2])
            Expanded(
              child: Column(children: [
                ilkUc[i].$4 ? Avatar(size: i == 0 ? 60 : 48) : _Bayrak(ilkUc[i].$2, i == 0 ? 60 : 48),
                const SizedBox(height: 6),
                Text(ilkUc[i].$1,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                const SizedBox(height: 6),
                Container(
                  width: double.infinity,
                  height: const [104.0, 80.0, 64.0][i],
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                      color: i == 0 ? MFColors.accent : MFDark.surface,
                      borderRadius: const BorderRadius.vertical(top: Radius.circular(16))),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Column(mainAxisSize: MainAxisSize.min, children: [
                      Text('${i + 1}',
                          style: TextStyle(
                              fontSize: i == 0 ? 34 : 26,
                              height: 1.1,
                              fontWeight: FontWeight.w900,
                              color: MFColors.onAccent)),
                      Text('${ilkUc[i].$3} gün',
                          style: const TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w700,
                              color: MFColors.onAccent)),
                    ]),
                  ),
                ),
              ]),
            ),
        ]),
      );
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

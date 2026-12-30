import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'post_screens.dart';
import 'workout_tab.dart' show fmtKg;

/// Medya ve Liste: üstte üç yuvarlak (sıralama, artı, medya), altında seçilen sayfa.
class MediaListTab extends StatefulWidget {
  const MediaListTab({super.key});
  @override
  State<MediaListTab> createState() => _MediaListTabState();
}

class _MediaListTabState extends State<MediaListTab> {
  bool _ranking = false;

  Future<void> _openRanking() async {
    setState(() => _ranking = true);
    if (StoreScope.of(context).listCountry == null) await _askConsent();
  }

  Future<void> _askConsent() async {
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

  Future<void> _add() async {
    final kind = await askOption(context, title: 'Ne paylaşmak istersin?', options: const [
      (Icons.photo_camera_rounded, 'Fotoğraf', 'photo'),
      (Icons.edit_rounded, 'Yazı', 'text'),
    ]);
    if (kind == null || !mounted) return;
    if (kind == 'text') return _compose(null);
    final from = await askPhotoSource(context);
    if (from == null || !mounted) return;
    final bytes = await pickPhoto(context, from, media: true);
    if (bytes != null && mounted) await _compose(bytes);
  }

  Future<void> _compose(Uint8List? photo) async {
    final added = await Navigator.of(context)
        .push<bool>(MaterialPageRoute(builder: (_) => ComposeScreen(photo: photo)));
    if (added == true && mounted) setState(() => _ranking = false);
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return ListView(
        padding: EdgeInsets.fromLTRB(20, MediaQuery.paddingOf(context).top + 20, 20, 28),
        children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceEvenly, children: [
            _Circle(
                icon: Icons.leaderboard_rounded,
                label: 'Sıralama',
                selected: _ranking,
                onTap: _openRanking),
            _Circle(icon: Icons.add_rounded, label: 'Ekle', big: true, onTap: _add),
            _Circle(
                icon: Icons.photo_library_rounded,
                label: 'Medya',
                selected: !_ranking,
                onTap: () => setState(() => _ranking = false)),
          ]),
          const SizedBox(height: 26),
          if (_ranking) ..._rankingPage(store) else ..._mediaPage(store),
        ]);
  }

  // ---------------- Sıralama ----------------

  List<Widget> _rankingPage(AppStore store) {
    final code = store.listCountry;
    if (code == null) {
      return [
        _Empty(
          icon: Icons.leaderboard_rounded,
          title: 'Listede değilsin',
          text: 'Listede görünmek için hangi bilgilerin paylaşılacağını onaylaman gerekiyor.',
          button: 'Bilgileri gör ve katıl',
          onTap: _askConsent,
        ),
      ];
    }
    final body = store.body!;
    return [
      Text('Sıralama', style: MFText.title),
      const SizedBox(height: 14),
      MFCard(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
              width: 44,
              height: 44,
              alignment: Alignment.center,
              decoration: const BoxDecoration(color: MFColors.accent, shape: BoxShape.circle),
              child: const Text('1',
                  style: TextStyle(
                      color: MFColors.onAccent, fontSize: 20, fontWeight: FontWeight.w900)),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Sen', style: MFText.heading),
                Text('${flagOf(code)} ${countries[code]}', style: MFText.body),
                Text('${body.heightCm} cm, ${fmtKg(body.weightKg)} kg', style: MFText.muted),
              ]),
            ),
          ]),
          const SizedBox(height: 16),
          StatWrap(stats: [
            ('Antrenman serisi', '${store.streak} gün'),
            ('Su serisi', '${store.waterStreak} gün'),
          ]),
        ]),
      ),
      const SizedBox(height: 16),
      Text(
          'Listede şimdilik yalnızca sen varsın. Başka sporcular, liste internete açıldığında '
          'burada sıralanacak.',
          style: MFText.muted),
      const SizedBox(height: 8),
      Text(
          'Su serisi, günlük su hedefini (${store.waterGoal} bardak) arka arkaya tutturduğun '
          'gün sayısıdır.',
          style: MFText.muted),
      const SizedBox(height: 12),
      Wrap(spacing: 8, children: [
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
    ];
  }

  // ---------------- Medya ----------------

  List<Widget> _mediaPage(AppStore store) {
    final draft = store.draftPhoto;
    return [
      if (draft != null) ...[
        MFCard(
          padding: const EdgeInsets.fromLTRB(18, 8, 8, 8),
          child: Row(children: [
            const Expanded(
                child: Text('Yarım kalan bir fotoğraf var.',
                    style: TextStyle(fontWeight: FontWeight.w700))),
            TextButton(onPressed: () => _compose(draft), child: const Text('Devam et')),
            IconButton(
                tooltip: 'Fotoğraftan vazgeç',
                onPressed: () => store.setDraftPhoto(null),
                icon: Icon(Icons.close_rounded, color: MFColors.textSoft)),
          ]),
        ),
        const SizedBox(height: 16),
      ],
      if (store.posts.isEmpty)
        _Empty(
          icon: Icons.photo_library_rounded,
          title: 'Henüz paylaşım yok',
          text: 'Fotoğraf ya da yazı ekle, serilerini karta koy. Kartlar bu telefonda durur; '
              'arkadaşlara WhatsApp, Instagram gibi uygulamalarla gönderilir.',
          button: 'İlk paylaşımı ekle',
          onTap: _add,
        )
      else ...[
        Text('Medya', style: MFText.title),
        const SizedBox(height: 14),
        for (final p in store.posts.reversed) ...[
          _PostCard(key: ObjectKey(p), post: p),
          const SizedBox(height: 16),
        ],
      ],
    ];
  }
}

class _Circle extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool big;
  final VoidCallback onTap;
  const _Circle(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.selected = false,
      this.big = false});
  @override
  Widget build(BuildContext context) {
    final size = big ? 76.0 : 64.0;
    return Semantics(
      button: true,
      selected: big ? null : selected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: onTap,
        child: Column(mainAxisSize: MainAxisSize.min, children: [
        SizedBox(
          height: 76,
          child: Center(
            child: Material(
              color: big ? MFColors.accent : (selected ? MFColors.text : MFColors.surface),
              shape: const CircleBorder(),
              clipBehavior: Clip.antiAlias,
              child: InkWell(
                onTap: onTap,
                child: SizedBox.square(
                  dimension: size,
                  child: Icon(icon,
                      size: big ? 40 : 28,
                      color: big
                          ? MFColors.onAccent
                          : (selected ? MFColors.bg : MFColors.text)),
                ),
              ),
            ),
          ),
        ),
        const SizedBox(height: 6),
        Text(label,
            style: TextStyle(
                fontSize: 13,
                color: MFColors.text,
                fontWeight: selected ? FontWeight.w900 : FontWeight.w600)),
        ]),
      ),
    );
  }
}

class _Empty extends StatelessWidget {
  final IconData icon;
  final String title;
  final String text;
  final String button;
  final VoidCallback onTap;
  const _Empty(
      {required this.icon,
      required this.title,
      required this.text,
      required this.button,
      required this.onTap});
  @override
  Widget build(BuildContext context) => MFCard(
        padding: const EdgeInsets.all(24),
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Icon(icon, size: 44, color: MFColors.bright),
          const SizedBox(height: 16),
          Text(title, style: MFText.title),
          const SizedBox(height: 8),
          Text(text, style: MFText.body),
          const SizedBox(height: 20),
          FilledButton(onPressed: onTap, child: Text(button)),
        ]),
      );
}

class _PostCard extends StatelessWidget {
  final Post post;
  const _PostCard({super.key, required this.post});

  Future<void> _delete(BuildContext context) async {
    final store = StoreScope.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (c) => AlertDialog(
        backgroundColor: MFColors.bg,
        title: const Text('Paylaşım silinsin mi?'),
        content: const Text('Bu telefondan silinir ve geri gelmez.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(c, false), child: const Text('Vazgeç')),
          TextButton(onPressed: () => Navigator.pop(c, true), child: const Text('Sil')),
        ],
      ),
    );
    if (ok == true) await store.removePost(post);
  }

  @override
  Widget build(BuildContext context) => MFCard(
        padding: EdgeInsets.zero,
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 6, 10),
            child: Row(children: [
              const Avatar(size: 40),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(StoreScope.of(context).profile.name,
                      style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 15)),
                  Text(postDate(post.at), style: MFText.small),
                ]),
              ),
              IconButton(
                  tooltip: 'Paylaşımı sil',
                  onPressed: () => _delete(context),
                  icon: Icon(Icons.delete_outline_rounded, color: MFColors.textSoft)),
            ]),
          ),
          PostBody(post: post),
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
            child: FilledButton.icon(
              onPressed: () => sharePost(context, post),
              icon: const Icon(Icons.share_rounded),
              label: const Text('Arkadaşlara gönder'),
            ),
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

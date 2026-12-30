import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/exercise_animation.dart';
import 'compare_screen.dart';
import 'compose_screen.dart';
import 'media_profile_screen.dart';
import 'media_search_screen.dart';
import 'mode_sheet.dart';
import 'post_card.dart';
import 'ranking_page.dart';

/// Medya ve Liste: paylaşım akışı ve sıralama. Alttaki çubukta soldan sağa
/// sıralama, ekle ve medya durur.
class MediaListTab extends StatefulWidget {
  final bool active;
  const MediaListTab({super.key, required this.active});
  @override
  State<MediaListTab> createState() => _MediaListTabState();
}

class _MediaListTabState extends State<MediaListTab> {
  static const _tags = ['', 'antrenman', 'yemek'];
  bool _ranking = false;
  int _tab = 0;
  final _scroll = ScrollController();

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _openRanking() async {
    setState(() => _ranking = true);
    if (StoreScope.of(context).listCountry == null) await askRankingConsent(context);
  }

  void _openFeed() {
    if (!_ranking && _scroll.hasClients) {
      _scroll.animateTo(0, duration: const Duration(milliseconds: 300), curve: Curves.easeOut);
    }
    setState(() => _ranking = false);
  }

  Future<void> _add() async {
    final store = StoreScope.of(context);
    final photoCount =
        store.posts.fold(0, (n, p) => n + (p.isComparison ? 0 : p.photoCount));
    final kind = await askOption(context, title: 'Ne paylaşmak istersin?', options: [
      (Icons.photo_camera_rounded, 'Fotoğraf', 'photo'),
      (Icons.edit_rounded, 'Yazı', 'text'),
      if (photoCount > 1) (Icons.compare_rounded, 'Öncesi ve sonrası', 'compare'),
    ]);
    if (kind == null || !mounted) return;
    if (kind == 'text') return _push(ComposeScreen(tag: _tags[_tab]));
    if (kind == 'compare') return _push(const CompareScreen());
    return _addPhoto();
  }

  Future<void> _addPhoto() async {
    final from = await askPhotoSource(context);
    if (from == null || !mounted) return;
    final photos = await pickPhotos(context, from, mediaLimit: Post.maxPhotos);
    if (photos.isNotEmpty && mounted) {
      await _push(ComposeScreen(photos: photos, tag: _tags[_tab]));
    }
  }

  /// Ekran yeni bir paylaşımla dönerse akışın başını açar.
  Future<void> _push(Widget screen) async {
    final added =
        await Navigator.of(context).push<bool>(MaterialPageRoute(builder: (_) => screen));
    if (added != true || !mounted) return;
    setState(() => _ranking = false);
    if (_scroll.hasClients) _scroll.jumpTo(0);
  }

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return TickerMode(
      enabled: widget.active,
      child: Stack(children: [
      Column(children: [
        SizedBox(height: top),
        _header(),
        Expanded(
          child: _ranking
              ? ListView(
                  padding: const EdgeInsets.only(bottom: 110), children: const [RankingPage()])
              : _feed(StoreScope.of(context)),
        ),
      ]),
      Positioned(left: 0, right: 0, bottom: 14, child: Center(child: _dock())),
    ]));
  }

  Widget _header() => SizedBox(
        height: 60,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Row(children: [
            Semantics(
              button: true,
              label: 'Profil sayfan',
              child: GestureDetector(
                onTap: () => Navigator.of(context).push(
                    MaterialPageRoute<void>(builder: (_) => const MediaProfileScreen())),
                child: const Avatar(size: 38),
              ),
            ),
            Expanded(
              child: Center(
                child: _ranking
                    ? Text('Sıralama', style: MFText.heading)
                    : const SizedBox.square(dimension: 40, child: MFLogo()),
              ),
            ),
            SizedBox(
              width: 38,
              child: IconButton(
                  tooltip: 'Paylaşımlarda ara',
                  padding: EdgeInsets.zero,
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<void>(builder: (_) => const MediaSearchScreen())),
                  icon: Icon(Icons.search_rounded, size: 27, color: MFColors.text)),
            ),
          ]),
        ),
      );

  Widget _dock() => Material(
        color: MFDark.surface,
        elevation: 6,
        shape: const StadiumBorder(side: BorderSide(color: MFDark.line)),
        child: Padding(
          padding: const EdgeInsets.all(6),
          child: Row(mainAxisSize: MainAxisSize.min, spacing: 10, children: [
            _DockButton(
                icon: Icons.leaderboard_rounded,
                label: 'Sıralama',
                selected: _ranking,
                onTap: _openRanking),
            _DockButton(icon: Icons.add_rounded, label: 'Ekle', accent: true, onTap: _add),
            _DockButton(
                icon: Icons.home_rounded,
                label: 'Medya',
                selected: !_ranking,
                onTap: _openFeed),
          ]),
        ),
      );

  Widget _feed(AppStore store) {
    final tag = _tags[_tab];
    final posts =
        store.posts.reversed.where((p) => tag.isEmpty || p.tag == tag).toList();
    final rows = <Widget>[
      for (final p in posts) PostRow(key: ValueKey(p.at), post: p),
    ];
    // Uygulamanın kendi kartları paylaşımların arasında, ilk ikisinden sonra durur.
    if (_tab != 2) {
      rows.insertAll(rows.length < 2 ? rows.length : 2, [
        if (store.sets.isNotEmpty && _tab == 0) _WeekRow(onShare: _push),
        _MoveOfDay(onShare: _push),
      ]);
    }
    final drafts = store.draftPhotos;
    return CustomScrollView(controller: _scroll, slivers: [
      SliverPersistentHeader(
        pinned: true,
        delegate: _TabsHeader(FeedTabs(
            labels: const ['Sana özel', 'Antrenman', 'Yemek'],
            index: _tab,
            onTap: (i) => setState(() => _tab = i))),
      ),
      SliverList.list(children: [
        if (drafts.isNotEmpty)
          Container(
            color: MFColors.surface,
            padding: const EdgeInsets.fromLTRB(16, 4, 4, 4),
            child: Row(children: [
              const Expanded(
                  child: Text('Yarım kalan bir paylaşım var.',
                      style: TextStyle(fontWeight: FontWeight.w700))),
              TextButton(
                  onPressed: () => _push(ComposeScreen(photos: drafts)),
                  child: const Text('Devam et')),
              IconButton(
                  tooltip: 'Paylaşımdan vazgeç',
                  onPressed: () => store.setDraftPhotos([]),
                  icon: Icon(Icons.close_rounded, color: MFColors.textSoft)),
            ]),
          ),
        _QuickCompose(
            onText: () => _push(ComposeScreen(tag: tag)),
            onPhoto: _addPhoto,
            onReady: _push),
        if (_tab == 2 && posts.isEmpty)
          Padding(
            padding: const EdgeInsets.all(28),
            child: Text(
                'Yemek paylaşımların burada toplanır. Beğendiğin tarifi Yemek bölümünden de '
                'gönderebilirsin.',
                textAlign: TextAlign.center,
                style: MFText.muted),
          ),
      ]),
      SliverList.builder(itemCount: rows.length, itemBuilder: (_, i) => rows[i]),
      const SliverToBoxAdapter(child: SizedBox(height: 110)),
    ]);
  }
}

class _TabsHeader extends SliverPersistentHeaderDelegate {
  final Widget child;
  const _TabsHeader(this.child);
  @override
  double get minExtent => 50;
  @override
  double get maxExtent => 50;
  @override
  Widget build(BuildContext context, double shrinkOffset, bool overlapsContent) => child;
  @override
  bool shouldRebuild(_TabsHeader old) => true;
}

class _DockButton extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool accent;
  final VoidCallback onTap;
  const _DockButton(
      {required this.icon,
      required this.label,
      required this.onTap,
      this.selected = false,
      this.accent = false});
  @override
  Widget build(BuildContext context) => Semantics(
        selected: accent ? null : selected,
        child: IconButton(
          tooltip: label,
          onPressed: onTap,
          style: IconButton.styleFrom(
              fixedSize: const Size.square(50),
              backgroundColor: accent
                  ? MFColors.accent
                  : selected
                      ? MFDark.text
                      : Colors.transparent),
          icon: Icon(icon,
              size: accent ? 30 : 25, color: selected ? MFDark.bg : MFDark.text),
        ),
      );
}

/// Akışın başındaki "Bugün ne çalıştın?" satırı; bugün set girildiyse
/// antrenmanı tek dokunuşla paylaşıma hazırlar.
class _QuickCompose extends StatelessWidget {
  final VoidCallback onText;
  final VoidCallback onPhoto;
  final ValueChanged<Widget> onReady;
  const _QuickCompose({required this.onText, required this.onPhoto, required this.onReady});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final today = store.todaySets;
    final names = {for (final s in today.reversed) exerciseById(s.exerciseId).name};
    final volume = today.fold(0.0, (v, s) => v + s.weight * s.reps);
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: MFColors.line))),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          const Avatar(size: 44),
          const SizedBox(width: 12),
          Expanded(
            child: InkWell(
              onTap: onText,
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 12),
                child: Text('Bugün ne çalıştın?',
                    style: TextStyle(fontSize: 18, color: MFColors.textSoft)),
              ),
            ),
          ),
          IconButton(
              tooltip: 'Fotoğraf paylaş',
              onPressed: onPhoto,
              icon: const Icon(Icons.image_outlined, color: MFColors.bright)),
        ]),
        if (names.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(left: 56, right: 8, bottom: 2),
            child: ActionChip(
              avatar: const Icon(Icons.fitness_center_rounded, size: 18, color: MFColors.bright),
              label: Text('Bugünkü ${today.length} seti paylaş'),
              labelStyle: TextStyle(fontWeight: FontWeight.w800, color: MFColors.text),
              backgroundColor: MFColors.bg,
              side: BorderSide(color: MFColors.line),
              shape: const StadiumBorder(),
              onPressed: () => onReady(ComposeScreen(
                tag: 'antrenman',
                text: 'Bugün çalıştıklarım: ${names.join(', ')}',
                exercise: names.length == 1 ? today.first.exerciseId : '',
                stats: [
                  ('Set', '${today.length}'),
                  if (volume > 0) ('Kaldırılan', '${volume.round()} kg'),
                  ('Antrenman serisi', '${store.streak} gün'),
                ],
              )),
            ),
          ),
      ]),
    );
  }
}

const _appIcon = ClipOval(
  child: ColoredBox(
    color: MFDark.bg,
    child: SizedBox.square(
      dimension: 44,
      child: Padding(padding: EdgeInsets.all(7), child: Image(image: AssetImage('assets/logo.png'))),
    ),
  ),
);

Widget _rowButtons(List<(IconData, String, VoidCallback)> buttons) => Wrap(children: [
      for (final (icon, label, onTap) in buttons)
        TextButton.icon(
            style: TextButton.styleFrom(
                padding: const EdgeInsets.only(right: 20),
                foregroundColor: MFColors.text,
                textStyle: const TextStyle(fontWeight: FontWeight.w800)),
            onPressed: onTap,
            icon: Icon(icon, size: 20, color: MFColors.bright),
            label: Text(label)),
    ]);

/// Uygulamanın her gün değişen hareket önerisi.
class _MoveOfDay extends StatelessWidget {
  final ValueChanged<Widget> onShare;
  const _MoveOfDay({required this.onShare});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final list = store.body?.trainsAtHome ?? true ? homeExercises : gymExercises;
    final now = DateTime.now();
    final day = DateTime.utc(now.year, now.month, now.day).millisecondsSinceEpoch ~/ 86400000;
    // Komşu günlerde benzer hareketler gelmesin diye liste adım adım atlanır.
    final e = list[day * 37 % list.length];
    return FeedRow(
      leading: _appIcon,
      name: 'MENTALITY FIT',
      detail: 'Günün hareketi',
      onTap: () => openExercise(context, e),
      children: [
        PostText('${e.name}: ${e.steps.first}', links: false),
        const SizedBox(height: 10),
        Container(
          height: 210,
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: BoxDecoration(
              color: MFColors.tile, borderRadius: BorderRadius.circular(20)),
          child: ExerciseAnimation(exerciseId: e.id),
        ),
        const SizedBox(height: 10),
        StatStrip(stats: [
          ('Kas grubu', e.muscle),
          if (e.level.isNotEmpty) ('Düzey', e.level),
        ]),
        _rowButtons([
          (Icons.play_arrow_rounded, 'Hareketi yap', () => openExercise(context, e)),
          (
            Icons.repeat_rounded,
            'Alıntıla',
            () => onShare(ComposeScreen(tag: 'antrenman', exercise: e.id))
          ),
        ]),
      ],
    );
  }
}

/// Son yedi günün antrenman özeti; paylaşılmadıkça yalnızca burada görünür.
class _WeekRow extends StatelessWidget {
  final ValueChanged<Widget> onShare;
  const _WeekRow({required this.onShare});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final days = store.last7Days;
    final now = DateTime.now();
    final from = DateTime(now.year, now.month, now.day - 6);
    final sets = store.sets.where((s) => !s.at.isBefore(from)).toList();
    final volume = sets.fold(0.0, (v, s) => v + s.weight * s.reps);
    final done = days.where((d) => d).length;
    final stats = [
      ('Antrenman günü', '$done / 7'),
      ('Set', '${sets.length}'),
      if (volume > 0) ('Kaldırılan', '${volume.round()} kg'),
    ];
    return FeedRow(
      leading: _appIcon,
      name: 'MENTALITY FIT',
      detail: 'Son 7 günün',
      children: [
        const SizedBox(height: 4),
        StatStrip(stats: stats),
        const SizedBox(height: 14),
        Semantics(
          label: 'Son yedi günün $done gününde antrenman var',
          excludeSemantics: true,
          child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            for (final (i, on) in days.indexed)
              Column(children: [
                Container(
                  width: 32,
                  height: 32,
                  decoration: BoxDecoration(
                      color: on ? MFColors.accent : Colors.transparent,
                      shape: BoxShape.circle,
                      border: on ? null : Border.all(color: MFColors.line, width: 2)),
                  child: on
                      ? const Icon(Icons.check_rounded, size: 19, color: MFColors.onAccent)
                      : null,
                ),
                const SizedBox(height: 4),
                Text(
                    const ['Pzt', 'Sal', 'Çar', 'Per', 'Cum', 'Cmt', 'Paz'][
                        from.add(Duration(days: i, hours: 12)).weekday - 1],
                    style: MFText.small),
              ]),
          ]),
        ),
        const SizedBox(height: 4),
        _rowButtons([
          (
            Icons.repeat_rounded,
            'Haftanı paylaş',
            () => onShare(ComposeScreen(
                tag: 'antrenman', text: 'Son 7 günüm #haftalık', stats: stats))
          ),
        ]),
      ],
    );
  }
}

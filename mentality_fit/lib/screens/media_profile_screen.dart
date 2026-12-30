import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import 'compare_screen.dart';
import 'post_card.dart';

/// Medyadaki profil sayfası: kapak, sayılar ve paylaşımlar.
class MediaProfileScreen extends StatefulWidget {
  const MediaProfileScreen({super.key});
  @override
  State<MediaProfileScreen> createState() => _MediaProfileScreenState();
}

class _MediaProfileScreenState extends State<MediaProfileScreen> {
  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = store.posts.reversed.toList();
    final photos = all.where((p) => p.hasPhoto).toList();
    final shown = switch (_tab) {
      0 => [...all.where((p) => p.pinned), ...all.where((p) => !p.pinned)],
      1 => photos,
      _ => all.where((p) => p.liked).toList(),
    };
    final country = store.listCountry;
    return Scaffold(
      body: CustomScrollView(slivers: [
        SliverAppBar(
          pinned: true,
          expandedHeight: 104,
          backgroundColor: MFDark.bg,
          foregroundColor: MFDark.text,
          surfaceTintColor: Colors.transparent,
          leading: const BackButton(color: MFDark.text),
          flexibleSpace: const FlexibleSpaceBar(background: CustomPaint(painter: _Banner())),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [
                Semantics(
                  button: true,
                  label: 'Profil fotoğrafını değiştir',
                  child: GestureDetector(
                      onTap: () => changePhoto(context), child: const Avatar(size: 68)),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Text(store.profile.name,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: MFText.title.copyWith(fontSize: 22)),
                    Text(store.handle, style: MFText.muted),
                    const SizedBox(height: 4),
                    Text(
                        '${store.profile.goal}'
                        '${country == null ? '' : ' · ${flagOf(country)} ${countries[country]}'}',
                        style: MFText.body),
                  ]),
                ),
              ]),
              const SizedBox(height: 18),
              StatStrip(stats: [
                ('Paylaşım', '${all.length}'),
                ('Antrenman günü', '${store.workoutDays}'),
                ('Seri', '${store.streak} gün'),
                ('Set', '${store.sets.length}'),
              ]),
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Örnek paylaşımları göster',
                    style: TextStyle(fontSize: 15, fontWeight: FontWeight.w700)),
                activeTrackColor: MFColors.accent,
                activeThumbColor: MFColors.onAccent,
                value: store.ornekGoster,
                onChanged: store.setOrnekGoster,
              ),
            ]),
          ),
        ),
        SliverToBoxAdapter(
          child: FeedTabs(
              labels: const ['Paylaşımlar', 'Fotoğraflar', 'Beğeniler'],
              index: _tab,
              onTap: (i) => setState(() => _tab = i)),
        ),
        if (_tab == 1 && photos.fold(0, (n, p) => n + (p.isComparison ? 0 : p.photoCount)) > 1)
          SliverToBoxAdapter(
            child: ListTile(
              leading: const Icon(Icons.compare_rounded, color: MFColors.bright),
              title: const Text('Öncesi ve sonrası',
                  style: TextStyle(fontWeight: FontWeight.w800)),
              subtitle: const Text('İki fotoğrafı seç, değişimi yan yana gör.'),
              trailing: Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
              onTap: () => Navigator.of(context)
                  .push(MaterialPageRoute<bool>(builder: (_) => const CompareScreen())),
            ),
          ),
        if (shown.isEmpty)
          SliverToBoxAdapter(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Text(
                  const [
                    'Henüz paylaşım yok.',
                    'Fotoğraflı paylaşımların burada toplanır.',
                    'Kalbe dokunduğun paylaşımlar burada durur.'
                  ][_tab],
                  textAlign: TextAlign.center,
                  style: MFText.muted),
            ),
          )
        else if (_tab == 1)
          SliverGrid.builder(
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: 3, mainAxisSpacing: 2, crossAxisSpacing: 2),
            itemCount: shown.length,
            itemBuilder: (_, i) => PostTile(post: shown[i]),
          )
        else
          SliverList.builder(
              itemCount: shown.length,
              itemBuilder: (_, i) => PostRow(
                  key: ValueKey(shown[i].at), post: shown[i], showPin: _tab == 0)),
        const SliverToBoxAdapter(child: SizedBox(height: 40)),
      ]),
    );
  }
}

/// Eğik kırmızı şeritli siyah kapak.
class _Banner extends CustomPainter {
  const _Banner();
  @override
  void paint(Canvas canvas, Size s) {
    canvas.drawRect(Offset.zero & s, Paint()..color = MFDark.bg);
    final red = Paint()..color = MFColors.accent;
    for (final (x, w) in const [(.52, .17), (.74, .08), (.87, .035)]) {
      final l = s.width * x, r = l + s.width * w, k = s.height * .45;
      canvas.drawPath(
          Path()
            ..moveTo(l + k, 0)
            ..lineTo(r + k, 0)
            ..lineTo(r - k, s.height)
            ..lineTo(l - k, s.height)
            ..close(),
          red);
    }
  }

  @override
  bool shouldRepaint(_Banner old) => false;
}

/// Altı çizgili sekmeler.
class FeedTabs extends StatelessWidget {
  final List<String> labels;
  final int index;
  final ValueChanged<int> onTap;
  const FeedTabs({super.key, required this.labels, required this.index, required this.onTap});
  @override
  Widget build(BuildContext context) => Container(
        height: 46,
        decoration: BoxDecoration(
            color: MFColors.bg, border: Border(bottom: BorderSide(color: MFColors.line))),
        child: Row(children: [
          for (final (i, label) in labels.indexed)
            Expanded(
              child: Semantics(
                button: true,
                selected: i == index,
                child: InkWell(
                  onTap: () => onTap(i),
                  child: Column(mainAxisAlignment: MainAxisAlignment.end, children: [
                    Expanded(
                      child: Center(
                        child: Text(label,
                            maxLines: 1,
                            style: TextStyle(
                                fontSize: 15,
                                fontWeight: i == index ? FontWeight.w900 : FontWeight.w600,
                                color: i == index ? MFColors.text : MFColors.textSoft)),
                      ),
                    ),
                    Container(
                      width: 56,
                      height: 4,
                      decoration: BoxDecoration(
                          color: i == index ? MFColors.accent : Colors.transparent,
                          borderRadius: BorderRadius.circular(2)),
                    ),
                  ]),
                ),
              ),
            ),
        ]),
      );
}

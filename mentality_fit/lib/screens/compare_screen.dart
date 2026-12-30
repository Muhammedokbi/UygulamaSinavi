import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import 'compose_screen.dart' show confirmMedia;
import 'post_card.dart';
import 'workout_tab.dart' show fmtKg;

/// Medyadaki iki fotoğraftan "Öncesi ve sonrası" kartı yapar.
class CompareScreen extends StatefulWidget {
  const CompareScreen({super.key});
  @override
  State<CompareScreen> createState() => _CompareScreenState();
}

class _CompareScreenState extends State<CompareScreen> {
  final _picked = <(Post, int)>[];
  bool _withWeight = false;
  bool _saving = false;

  void _tap((Post, int) p) => setState(() {
        if (_picked.remove(p)) return;
        if (_picked.length == 2) _picked.removeAt(0);
        _picked.add(p);
      });

  Future<void> _save(AppStore store, Post preview) async {
    if (!await confirmMedia(context, preview) || !mounted) return;
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      // Kart kendi kopyasını taşır; asıl paylaşım silinse de bozulmaz.
      final photos = [for (final (p, i) in _sorted) (await store.postBytes(p))[i]];
      await store.addPost(photos: photos, stats: preview.stats, dates: preview.dates);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Karşılaştırma kaydedilemedi: $e');
      messenger.showSnackBar(
          const SnackBar(content: Text('Karşılaştırma kaydedilemedi. Fotoğraflar açılamadı.')));
      if (mounted) setState(() => _saving = false);
    }
  }

  /// Eski tarihli olan önce gelir; aynı paylaşımdaysa fotoğraf sırası geçerli.
  List<(Post, int)> get _sorted => [..._picked]..sort((a, b) {
      final c = a.$1.at.compareTo(b.$1.at);
      return c != 0 ? c : a.$2.compareTo(b.$2);
    });

  Post? _preview(AppStore store) {
    if (_picked.length < 2) return null;
    final [a, b] = _sorted;
    final (from, to) = (a.$1.at, b.$1.at);
    final days = DateTime.utc(to.year, to.month, to.day)
        .difference(DateTime.utc(from.year, from.month, from.day))
        .inDays;
    final w0 = store.weightOn(from), w1 = store.weightOn(to);
    final diff = w0 == null || w1 == null ? 0.0 : w1 - w0;
    String? file((Post, int) p) => p.$1.files.isEmpty ? null : p.$1.files[p.$2];
    return Post(
      at: to,
      files: [?file(a), ?file(b)],
      bytes: [
        for (final p in [a, b])
          if (p.$1.files.isEmpty) p.$1.bytes[p.$2]
      ],
      dates: [dayLabel(from), dayLabel(to)],
      stats: [
        if (days > 0) ('Geçen süre', '$days gün'),
        if (_withWeight)
          ('Kilo farkı',
              '${diff > 0 ? '+' : diff < 0 ? '−' : ''}${fmtKg(diff.abs())} kg'),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final all = [
      for (final p in store.posts.reversed)
        if (!p.isComparison)
          for (var i = 0; i < p.photoCount; i++) (p, i),
    ];
    final preview = _preview(store);
    return Scaffold(
      appBar: AppBar(backgroundColor: MFColors.bg, title: const Text('Öncesi ve sonrası')),
      body: SafeArea(
        child: all.length < 2
            ? Padding(
                padding: const EdgeInsets.all(24),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Icon(Icons.compare_rounded, size: 44, color: MFColors.bright),
                  const SizedBox(height: 16),
                  Text('İki fotoğraf gerekiyor', style: MFText.title),
                  const SizedBox(height: 8),
                  Text(
                      'Medyaya farklı günlerde çekilmiş en az iki fotoğraf ekle, '
                      'sonra burada yan yana koy.',
                      style: MFText.body),
                ]),
              )
            : CustomScrollView(slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 20, 16),
                  sliver: SliverList.list(children: [
                    if (preview == null)
                      Text(
                          _picked.isEmpty
                              ? 'Karşılaştırılacak iki fotoğrafa dokun.'
                              : 'Bir fotoğraf daha seç.',
                          style: MFText.body)
                    else ...[
                      ClipRRect(
                        borderRadius: BorderRadius.circular(22),
                        child: ColoredBox(
                            color: MFColors.surface, child: PostBody(post: preview)),
                      ),
                      SwitchListTile(
                        contentPadding: EdgeInsets.zero,
                        title: const Text('Kilo farkını karta yaz',
                            style: TextStyle(fontWeight: FontWeight.w700)),
                        activeTrackColor: MFColors.accent,
                        activeThumbColor: MFColors.onAccent,
                        value: _withWeight,
                        onChanged: (v) => setState(() => _withWeight = v),
                      ),
                      const SizedBox(height: 4),
                      FilledButton(
                          onPressed: _saving ? null : () => _save(store, preview),
                          child: Text(_saving ? 'Kaydediliyor' : 'Medyaya ekle')),
                      const SizedBox(height: 16),
                      Text('Fotoğrafları değiştir', style: MFText.heading),
                    ],
                  ]),
                ),
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  sliver: SliverGrid.builder(
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 3, mainAxisSpacing: 6, crossAxisSpacing: 6),
                    itemCount: all.length,
                    itemBuilder: (_, i) => _tile(all[i]),
                  ),
                ),
              ]),
      ),
    );
  }

  Widget _tile((Post, int) item) {
    final on = _picked.contains(item);
    return Semantics(
      button: true,
      selected: on,
      label: '${dayLabel(item.$1.at)} fotoğrafı',
      child: GestureDetector(
        onTap: () => _tap(item),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(12),
          child: Stack(fit: StackFit.expand, children: [
            PostPhoto(postImages(context, item.$1)[item.$2], decodeWidth: 400),
            if (on)
              DecoratedBox(
                  decoration: BoxDecoration(
                      border: Border.all(color: MFColors.accent, width: 4),
                      borderRadius: BorderRadius.circular(12))),
            if (on)
              const Positioned(
                right: 8,
                top: 8,
                child: CircleAvatar(
                    radius: 12,
                    backgroundColor: MFColors.accent,
                    child: Icon(Icons.check_rounded, size: 16, color: MFColors.onAccent)),
              ),
          ]),
        ),
      ),
    );
  }
}

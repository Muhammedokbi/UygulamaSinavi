import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import 'post_card.dart';

/// Paylaşımlarda yazı, #etiket, hareket ve bilgi arar.
class MediaSearchScreen extends StatefulWidget {
  final String query;
  const MediaSearchScreen({super.key, this.query = ''});
  @override
  State<MediaSearchScreen> createState() => _MediaSearchScreenState();
}

class _MediaSearchScreenState extends State<MediaSearchScreen> {
  late final _text = TextEditingController(text: widget.query);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  static bool _matches(Post p, String q) => q.startsWith('#')
      ? p.hashtags.any((t) => t.startsWith(q))
      : foldTr([
          p.text,
          tagLabel(p.tag),
          if (p.exercise.isNotEmpty) exerciseById(p.exercise).name,
          for (final r in p.replies) r.text,
          for (final (k, v) in p.stats) '$k $v',
        ].join(' '))
          .contains(q);

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final q = foldTr(_text.text);
    final hits =
        q.isEmpty ? const <Post>[] : store.posts.reversed.where((p) => _matches(p, q)).toList();
    final tags = <String, (String, int)>{};
    for (final p in store.posts) {
      for (final m in Post.hashtag.allMatches(p.text)) {
        final k = foldTr(m[0]!);
        tags[k] = (m[0]!, (tags[k]?.$2 ?? 0) + 1);
      }
    }
    final top = tags.values.toList()..sort((a, b) => b.$2.compareTo(a.$2));
    return Scaffold(
      appBar: AppBar(
        backgroundColor: MFColors.bg,
        titleSpacing: 0,
        title: Padding(
          padding: const EdgeInsets.only(right: 16),
          child: TextField(
            controller: _text,
            autofocus: widget.query.isEmpty,
            onChanged: (_) => setState(() {}),
            decoration: const InputDecoration(
                hintText: 'Paylaşımlarda ara',
                prefixIcon: Icon(Icons.search_rounded),
                isDense: true),
          ),
        ),
      ),
      body: q.isEmpty
          ? ListView(children: [
              if (top.isEmpty)
                Padding(
                  padding: const EdgeInsets.all(20),
                  child: Text(
                      'Yazına #göğüs ya da #koşu gibi etiketler koyarsan burada toplanır.',
                      style: MFText.body),
                ),
              for (final (tag, n) in top.take(20))
                ListTile(
                  title: Text(tag, style: const TextStyle(fontWeight: FontWeight.w800)),
                  subtitle: Text('$n kez kullanıldı'),
                  onTap: () => setState(() => _text.text = tag),
                ),
            ])
          : hits.isEmpty
              ? Center(child: Text('Bununla eşleşen paylaşım yok.', style: MFText.muted))
              : ListView.builder(
                  itemCount: hits.length, itemBuilder: (_, i) => PostRow(post: hits[i])),
    );
  }
}

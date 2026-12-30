import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'compose_screen.dart';
import 'photo_viewer.dart';
import 'share_sheet.dart';

const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];

String dayLabel(DateTime d) => '${d.day} ${_months[d.month - 1]} ${d.year}';

String postDate(DateTime d) {
  final now = DateTime.now();
  final days = DateTime.utc(now.year, now.month, now.day)
      .difference(DateTime.utc(d.year, d.month, d.day))
      .inDays;
  final day = switch (days) { 0 => 'Bugün', 1 => 'Dün', _ => dayLabel(d) };
  return '$day, ${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';
}

List<ImageProvider> postImages(BuildContext context, Post p) => [
      for (final b in p.bytes) MemoryImage(b),
      for (final f in StoreScope.of(context).postFiles(p)) FileImage(f),
    ];

/// Karttaki bilgi kutuları.
class StatWrap extends StatelessWidget {
  final List<(String, String)> stats;
  const StatWrap({super.key, required this.stats});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 8, runSpacing: 8, children: [
        for (final (label, value) in stats)
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
            decoration:
                BoxDecoration(color: MFColors.tile, borderRadius: BorderRadius.circular(16)),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(value,
                  style: TextStyle(
                      fontSize: 18, fontWeight: FontWeight.w900, color: MFColors.text)),
              Text(label, style: MFText.small),
            ]),
          ),
      ]);
}

/// Kırpılarak alanını dolduran fotoğraf; dosya açılamazsa simge gösterir.
class PostPhoto extends StatelessWidget {
  final ImageProvider image;
  final int? decodeWidth; // küçük gösterimde bellekten kazanır
  const PostPhoto(this.image, {super.key, this.decodeWidth});
  @override
  Widget build(BuildContext context) => Image(
        image: ResizeImage.resizeIfNeeded(decodeWidth, null, image),
        width: double.infinity,
        height: double.infinity,
        fit: BoxFit.cover,
        gaplessPlayback: true,
        semanticLabel: 'Paylaşılan fotoğraf',
        errorBuilder: (_, _, _) => ColoredBox(
          color: MFColors.tile,
          child: Center(
              child: Icon(Icons.broken_image_rounded, size: 36, color: MFColors.textSoft)),
        ),
      );
}

/// Bir ile dört arası fotoğrafı tek alana dizer; karşılaştırmada tarihleri de yazar.
class PhotoCollage extends StatelessWidget {
  final Post post;
  final ValueChanged<int>? onTap;
  const PhotoCollage({super.key, required this.post, this.onTap});

  @override
  Widget build(BuildContext context) {
    final images = postImages(context, post);
    Widget cell(int i) {
      Widget photo = PostPhoto(images[i]);
      if (post.isComparison) {
        photo = Stack(fit: StackFit.expand, children: [
          photo,
          Positioned(
            left: 8,
            right: 8,
            bottom: 8,
            child: Align(
              alignment: Alignment.bottomLeft,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
                decoration: BoxDecoration(
                    color: i == 0 ? MFDark.bg : MFColors.accent,
                    borderRadius: BorderRadius.circular(12)),
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(i == 0 ? 'Öncesi' : 'Sonrası',
                      style: const TextStyle(
                          color: MFColors.onAccent, fontWeight: FontWeight.w900, fontSize: 14)),
                  Text(post.dates[i],
                      style: const TextStyle(color: MFColors.onAccent, fontSize: 12)),
                ]),
              ),
            ),
          ),
        ]);
      }
      return Expanded(
        child: onTap == null ? photo : GestureDetector(onTap: () => onTap!(i), child: photo),
      );
    }

    Widget line(Axis axis, List<Widget> children) => Flex(
        direction: axis,
        spacing: 3,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children);
    Widget row(int a, int b) => line(Axis.horizontal, [cell(a), cell(b)]);
    return switch (images.length) {
      0 => const SizedBox.shrink(),
      1 => line(Axis.vertical, [cell(0)]),
      2 => row(0, 1),
      3 => line(Axis.horizontal, [
          cell(0),
          Expanded(child: line(Axis.vertical, [cell(1), cell(2)])),
        ]),
      _ => line(Axis.vertical, [Expanded(child: row(0, 1)), Expanded(child: row(2, 3))]),
    };
  }
}

/// Hazır fotoğrafın kaynağı.
class CreditLine extends StatelessWidget {
  final String text;
  const CreditLine(this.text, {super.key});
  @override
  Widget build(BuildContext context) => Padding(
        padding: const EdgeInsets.fromLTRB(16, 6, 16, 0),
        child: Text(text, style: TextStyle(fontSize: 11, color: MFColors.textSoft)),
      );
}

/// Paylaşımın fotoğrafları, yazısı ve bilgileri; akışta ve gönderilen kartta aynı.
class PostBody extends StatelessWidget {
  final Post post;
  final ValueChanged<int>? onPhoto;
  const PostBody({super.key, required this.post, this.onPhoto});
  @override
  Widget build(BuildContext context) =>
      Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        if (post.hasPhoto)
          AspectRatio(aspectRatio: .9, child: PhotoCollage(post: post, onTap: onPhoto)),
        if (post.credit.isNotEmpty) CreditLine(post.credit),
        if (post.text.isNotEmpty || post.stats.isNotEmpty)
          Padding(
            padding: EdgeInsets.fromLTRB(16, post.hasPhoto ? 14 : 0, 16, 0),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (post.text.isNotEmpty)
                Text(post.text,
                    style: post.hasPhoto
                        ? MFText.body
                        : MFText.body.copyWith(fontSize: 20, fontWeight: FontWeight.w700)),
              if (post.text.isNotEmpty && post.stats.isNotEmpty) const SizedBox(height: 14),
              if (post.stats.isNotEmpty) StatWrap(stats: post.stats),
            ]),
          ),
        const SizedBox(height: 16),
      ]);
}

/// Akıştaki kart.
class PostCard extends StatelessWidget {
  final Post post;
  const PostCard({super.key, required this.post});

  Future<void> _delete(BuildContext context) async {
    final store = StoreScope.of(context);
    final ok = await confirm(context,
        title: 'Paylaşım silinsin mi?',
        text: 'Bu telefondan silinir ve geri gelmez.',
        action: 'Sil');
    if (ok) await store.removePost(post);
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
                  tooltip: 'Paylaşımı düzenle',
                  onPressed: () => Navigator.of(context).push(
                      MaterialPageRoute<bool>(builder: (_) => ComposeScreen(edit: post))),
                  icon: Icon(Icons.edit_rounded, color: MFColors.textSoft)),
              IconButton(
                  tooltip: 'Paylaşımı sil',
                  onPressed: () => _delete(context),
                  icon: Icon(Icons.delete_outline_rounded, color: MFColors.textSoft)),
            ]),
          ),
          PostBody(
              post: post,
              onPhoto: (i) => showPhotos(context, postImages(context, post), i)),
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

/// Izgaradaki küçük kare.
class PostTile extends StatelessWidget {
  final Post post;
  final VoidCallback onTap;
  const PostTile({super.key, required this.post, required this.onTap});
  @override
  Widget build(BuildContext context) {
    final images = postImages(context, post);
    return Semantics(
      button: true,
      label: '${postDate(post.at)} paylaşımı',
      child: Material(
        color: MFColors.surface,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: images.isEmpty
              ? Padding(
                  padding: const EdgeInsets.all(10),
                  child: Text(
                      post.text.isNotEmpty
                          ? post.text
                          : post.stats.map((s) => '${s.$1}: ${s.$2}').join('\n'),
                      maxLines: 5,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                          fontSize: 13, fontWeight: FontWeight.w700, color: MFColors.text)),
                )
              : Stack(fit: StackFit.expand, children: [
                  PostPhoto(images.first, decodeWidth: 400),
                  if (images.length > 1)
                    Positioned(
                      right: 6,
                      top: 6,
                      child: CircleAvatar(
                        radius: 13,
                        backgroundColor: MFDark.bg,
                        child: Icon(
                            post.isComparison
                                ? Icons.compare_rounded
                                : Icons.filter_none_rounded,
                            size: 14,
                            color: MFDark.text),
                      ),
                    ),
                ]),
        ),
      ),
    );
  }
}

/// Izgaradan açılan tek paylaşım. Silinince kendiliğinden kapanır.
class PostScreen extends StatelessWidget {
  final DateTime at;
  const PostScreen({super.key, required this.at});
  @override
  Widget build(BuildContext context) {
    final post = StoreScope.of(context).posts.where((p) => p.at == at).firstOrNull;
    if (post == null) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (context.mounted && (ModalRoute.of(context)?.isCurrent ?? false)) {
          Navigator.of(context).pop();
        }
      });
    }
    return Scaffold(
      appBar: AppBar(backgroundColor: MFColors.bg, title: const Text('Paylaşım')),
      body: SafeArea(
        child: ListView(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            children: [if (post != null) PostCard(post: post)]),
      ),
    );
  }
}

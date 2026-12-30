import 'package:flutter/gestures.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import '../widgets/exercise_animation.dart';
import 'compose_screen.dart';
import 'media_search_screen.dart';
import 'mode_sheet.dart';
import 'photo_viewer.dart';
import 'post_screen.dart';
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

/// Akıştaki kısa zaman: "şimdi", "5 dk", "3 sa", "2 g", "12 Ara".
String shortAge(DateTime d) {
  final now = DateTime.now();
  final age = now.difference(d);
  if (age.inMinutes < 1) return 'şimdi';
  if (age.inHours < 1) return '${age.inMinutes} dk';
  if (age.inDays < 1) return '${age.inHours} sa';
  if (age.inDays < 7) return '${age.inDays} g';
  final day = '${d.day} ${_months[d.month - 1].substring(0, 3)}';
  return d.year == now.year ? day : '$day ${d.year}';
}

List<ImageProvider> postImages(BuildContext context, Post p) => [
      for (final b in p.bytes) MemoryImage(b),
      for (final f in StoreScope.of(context).postFiles(p)) FileImage(f),
      for (final a in p.assets) AssetImage(a),
    ];

/// Skor tabelası gibi yan yana büyük sayılar.
class StatStrip extends StatelessWidget {
  final List<(String, String)> stats;
  final Color? color;
  final Color? labelColor;
  const StatStrip({super.key, required this.stats, this.color, this.labelColor});
  @override
  Widget build(BuildContext context) => Wrap(spacing: 20, runSpacing: 8, children: [
        for (final (label, value) in stats)
          Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(value,
                    style: TextStyle(
                        fontSize: 19,
                        height: 1.2,
                        fontWeight: FontWeight.w900,
                        letterSpacing: -.5,
                        color: color ?? MFColors.text)),
                Text(label,
                    style: TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w600,
                        color: labelColor ?? MFColors.textSoft)),
              ]),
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
            top: 8,
            child: Align(
              alignment: Alignment.topLeft,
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

/// #etiketleri vurgulu yazı; etikete dokununca o etiketin paylaşımları açılır.
class PostText extends StatefulWidget {
  final String text;
  final double size;
  final int? maxLines;
  final bool links;
  const PostText(this.text, {super.key, this.size = 15.5, this.maxLines, this.links = true});
  @override
  State<PostText> createState() => _PostTextState();
}

class _PostTextState extends State<PostText> {
  final _taps = <TapGestureRecognizer>[];

  void _clear() {
    for (final t in _taps) {
      t.dispose();
    }
    _taps.clear();
  }

  @override
  void dispose() {
    _clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    _clear();
    final spans = <TextSpan>[];
    widget.text.splitMapJoin(Post.hashtag, onMatch: (m) {
      TapGestureRecognizer? tap;
      if (widget.links) {
        tap = TapGestureRecognizer()
          ..onTap = () => Navigator.of(context).push(MaterialPageRoute<void>(
              builder: (_) => MediaSearchScreen(query: m[0]!)));
        _taps.add(tap);
      }
      spans.add(TextSpan(
          text: m[0],
          recognizer: tap,
          style: TextStyle(
              // Siyah zeminde koyu kırmızı okunmuyor.
              color: MFColors.dark ? const Color(0xFFFF6B6B) : MFColors.accent,
              fontWeight: FontWeight.w700)));
      return '';
    }, onNonMatch: (s) {
      if (s.isNotEmpty) spans.add(TextSpan(text: s));
      return '';
    });
    return Text.rich(TextSpan(children: spans),
        maxLines: widget.maxLines,
        overflow: widget.maxLines == null ? null : TextOverflow.ellipsis,
        style: TextStyle(fontSize: widget.size, height: 1.4, color: MFColors.text));
  }
}

BoxDecoration _frame() => BoxDecoration(
    border: Border.all(color: MFColors.line), borderRadius: BorderRadius.circular(18));

/// Paylaşımın yazısı, fotoğrafları, bilgileri ve eki; akışta ve gönderilen kartta aynı.
class PostContent extends StatelessWidget {
  final Post post;
  final ValueChanged<int>? onPhoto;
  final double textSize;
  final bool links;
  const PostContent(
      {super.key, required this.post, this.onPhoto, this.textSize = 15.5, this.links = true});

  @override
  Widget build(BuildContext context) {
    final exercise = post.exercise.isEmpty ? null : exerciseById(post.exercise);
    const gap = SizedBox(height: 10);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (post.text.isNotEmpty) PostText(post.text, size: textSize, links: links),
      if (post.hasPhoto) ...[
        if (post.text.isNotEmpty) gap,
        ClipRRect(
          borderRadius: BorderRadius.circular(18),
          child: AspectRatio(
            aspectRatio: post.isComparison ? 1 : 1.2,
            child: Stack(fit: StackFit.expand, children: [
              PhotoCollage(post: post, onTap: onPhoto),
              if (post.stats.isNotEmpty)
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: 0,
                  child: IgnorePointer(
                    child: DecoratedBox(
                      decoration: const BoxDecoration(
                          gradient: LinearGradient(
                              begin: Alignment.topCenter,
                              end: Alignment.bottomCenter,
                              colors: [Color(0x00000000), Color(0xB3000000), Color(0xE6000000)])),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(14, 36, 14, 10),
                        child: StatStrip(
                            stats: post.stats, color: MFDark.text, labelColor: MFDark.text),
                      ),
                    ),
                  ),
                ),
            ]),
          ),
        ),
        if (post.credit.isNotEmpty)
          Padding(
            padding: const EdgeInsets.only(top: 6),
            child: Text(post.credit, style: TextStyle(fontSize: 11, color: MFColors.textSoft)),
          ),
      ] else if (exercise != null) ...[
        if (post.text.isNotEmpty) gap,
        ExerciseCard(exercise, stats: post.stats, live: links),
      ] else if (post.stats.isNotEmpty) ...[
        if (post.text.isNotEmpty) gap,
        Container(
          width: double.infinity,
          padding: const EdgeInsets.fromLTRB(14, 10, 14, 10),
          decoration: _frame(),
          child: StatStrip(stats: post.stats),
        ),
      ],
      if (exercise != null && post.hasPhoto) ...[gap, ExerciseAttachment(exercise, open: links)],
      if (post.quoted != null) ...[gap, QuotedPost(at: post.quoted!, open: links)],
    ]);
  }
}

/// Fotoğrafsız spor paylaşımının görseli: hareketi yapan karakter ve sayılar.
class ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final List<(String, String)> stats;

  /// Oynasın ve dokununca hareket açılsın mı.
  final bool live;
  const ExerciseCard(this.exercise, {super.key, this.stats = const [], this.live = true});
  @override
  Widget build(BuildContext context) => Material(
        color: MFDark.surface,
        borderRadius: BorderRadius.circular(18),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: live ? () => openExercise(context, exercise) : null,
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            AspectRatio(
              aspectRatio: 1.9,
              child: Padding(
                padding: const EdgeInsets.all(8),
                child: ExerciseAnimation(exerciseId: exercise.id, playing: live),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('${exercise.name} · ${exercise.muscle}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                        fontSize: 14, fontWeight: FontWeight.w800, color: MFDark.text)),
                if (stats.isNotEmpty) ...[
                  const SizedBox(height: 8),
                  StatStrip(stats: stats, color: MFDark.text, labelColor: MFDark.textSoft),
                ],
              ]),
            ),
          ]),
        ),
      );
}

/// Paylaşıma iliştirilen hareket.
class ExerciseAttachment extends StatelessWidget {
  final Exercise exercise;
  final bool open;
  final VoidCallback? onRemove;
  const ExerciseAttachment(this.exercise, {super.key, this.open = true, this.onRemove});
  @override
  Widget build(BuildContext context) => Material(
        color: Colors.transparent,
        shape: RoundedRectangleBorder(
            side: BorderSide(color: MFColors.line), borderRadius: BorderRadius.circular(18)),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: open ? () => openExercise(context, exercise) : null,
          child: Row(children: [
            Container(
              width: 76,
              height: 76,
              padding: const EdgeInsets.all(6),
              color: MFColors.tile,
              child: ExerciseAnimation(exerciseId: exercise.id, playing: false),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(exercise.name,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w800)),
                    const SizedBox(height: 2),
                    Text(exercise.muscle,
                        maxLines: 1, overflow: TextOverflow.ellipsis, style: MFText.muted),
                  ]),
            ),
            if (onRemove != null)
              IconButton(
                  tooltip: 'Hareketi çıkar',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close_rounded))
            else if (open)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(Icons.chevron_right_rounded, color: MFColors.textSoft),
              ),
          ]),
        ),
      );
}

/// Alıntılanan paylaşımın küçük hali.
class QuotedPost extends StatelessWidget {
  final DateTime at;
  final bool open;
  const QuotedPost({super.key, required this.at, this.open = true});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final p = store.postAt(at);
    if (p == null) {
      return Container(
          width: double.infinity,
          padding: const EdgeInsets.all(14),
          decoration: _frame(),
          child: Text('Alıntılanan paylaşım silinmiş.', style: MFText.muted));
    }
    final photo = postImages(context, p).firstOrNull;
    return Material(
      color: Colors.transparent,
      shape: RoundedRectangleBorder(
          side: BorderSide(color: MFColors.line), borderRadius: BorderRadius.circular(18)),
      clipBehavior: Clip.antiAlias,
      child: InkWell(
        onTap: open ? () => openPost(context, p) : null,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text(dayLabel(p.at),
                    style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w800)),
                if (p.text.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  PostText(p.text, size: 14, maxLines: 3, links: false),
                ],
                if (p.stats.isNotEmpty) ...[
                  const SizedBox(height: 4),
                  Text(p.stats.map((s) => '${s.$1}: ${s.$2}').join('  '),
                      maxLines: 2, overflow: TextOverflow.ellipsis, style: MFText.small),
                ],
              ]),
            ),
            if (photo != null) ...[
              const SizedBox(width: 12),
              ClipRRect(
                borderRadius: BorderRadius.circular(12),
                child: SizedBox.square(dimension: 72, child: PostPhoto(photo, decodeWidth: 220)),
              ),
            ],
          ]),
        ),
      ),
    );
  }
}

Future<void> openPost(BuildContext context, Post p) => Navigator.of(context)
    .push(MaterialPageRoute<void>(builder: (_) => PostScreen(at: p.at)));

/// Paylaşımın altındaki simge ve sayısı.
class FeedAction extends StatelessWidget {
  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final int count;
  final bool on;
  const FeedAction(this.icon, this.label, this.onTap,
      {super.key, this.count = 0, this.on = false});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        selected: on ? true : null,
        label: count > 0 ? '$label, $count' : label,
        excludeSemantics: true,
        onTap: onTap,
        child: InkResponse(
          onTap: onTap,
          radius: 24,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 42, minWidth: 52),
            child: Row(mainAxisSize: MainAxisSize.min, children: [
              Icon(icon, size: 19, color: on ? MFColors.bright : MFColors.textSoft),
              if (count > 0) ...[
                const SizedBox(width: 5),
                Text('$count',
                    style: TextStyle(
                        fontSize: 13, fontWeight: FontWeight.w600, color: MFColors.textSoft)),
              ],
            ]),
          ),
        ),
      );
}

/// Yanıt, alıntı, beğeni ve gönderme.
class PostActions extends StatelessWidget {
  final Post post;
  final VoidCallback onReply;
  const PostActions({super.key, required this.post, required this.onReply});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final quotes = store.posts.where((p) => p.quoted == post.at).length;
    return Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
      FeedAction(Icons.mode_comment_outlined, 'Yanıtla', onReply, count: post.replies.length),
      FeedAction(
          Icons.repeat_rounded,
          'Alıntıla',
          () => Navigator.of(context).push(MaterialPageRoute<bool>(
              builder: (_) => ComposeScreen(quoted: post.at, tag: post.tag))),
          count: quotes),
      FeedAction(post.liked ? Icons.favorite_rounded : Icons.favorite_border_rounded,
          post.liked ? 'Beğeniyi geri al' : 'Beğen',
          () => store.updatePost(post.copyWith(liked: !post.liked)),
          on: post.liked),
      FeedAction(Icons.ios_share_rounded, 'Arkadaşlara gönder', () => sharePost(context, post)),
    ]);
  }
}

/// Paylaşımın üç nokta menüsü.
class PostMenu extends StatelessWidget {
  final Post post;
  const PostMenu({super.key, required this.post});

  Future<void> _open(BuildContext context) async {
    final store = StoreScope.of(context);
    final pick = await askOption(context, options: [
      (Icons.edit_outlined, 'Düzenle', 'edit'),
      (Icons.push_pin_outlined, post.pinned ? 'Profilden kaldır' : 'Profilin üstüne sabitle', 'pin'),
      (Icons.delete_outline_rounded, 'Sil', 'delete'),
    ]);
    if (pick == null || !context.mounted) return;
    switch (pick) {
      case 'edit':
        await Navigator.of(context)
            .push(MaterialPageRoute<bool>(builder: (_) => ComposeScreen(edit: post)));
      case 'pin':
        await store.pinPost(post);
      case 'delete':
        final ok = await confirm(context,
            title: 'Paylaşım silinsin mi?',
            text: 'Bu telefondan silinir ve geri gelmez.',
            action: 'Sil');
        if (ok) await store.removePost(post);
    }
  }

  @override
  Widget build(BuildContext context) => IconButton(
      tooltip: 'Paylaşım seçenekleri',
      visualDensity: VisualDensity.compact,
      onPressed: () => _open(context),
      icon: Icon(Icons.more_horiz_rounded, color: MFColors.textSoft));
}

/// "Antrenman" ve "Yemek" etiketi.
String tagLabel(String tag) =>
    const {'antrenman': 'Antrenman', 'yemek': 'Yemek', 'oyun': 'Oyun'}[tag] ?? '';

/// Akıştaki paylaşım: solda yuvarlak fotoğraf, sağda içerik.
class PostRow extends StatelessWidget {
  final Post post;
  final bool showPin;
  const PostRow({super.key, required this.post, this.showPin = false});

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    return FeedRow(
      onTap: () => openPost(context, post),
      leading: const Avatar(size: 40),
      above: showPin && post.pinned ? 'Sabitlendi' : null,
      name: store.profile.name,
      detail: '${store.handle} · ${shortAge(post.at)}',
      trailing: PostMenu(post: post),
      children: [
        PostContent(
            post: post, onPhoto: (i) => showPhotos(context, postImages(context, post), i)),
        PostActions(post: post, onReply: () => openPost(context, post)),
      ],
    );
  }
}

/// Akış satırının ortak düzeni.
class FeedRow extends StatelessWidget {
  final Widget leading;
  final String? above;
  final String name;
  final String detail;
  final Widget? trailing;
  final List<Widget> children;
  final VoidCallback? onTap;
  const FeedRow(
      {super.key,
      required this.leading,
      required this.name,
      required this.detail,
      required this.children,
      this.above,
      this.trailing,
      this.onTap});

  @override
  Widget build(BuildContext context) => Material(
        color: MFColors.bg,
        child: InkWell(
          onTap: onTap,
          child: Container(
            padding: const EdgeInsets.fromLTRB(12, 10, 12, 0),
            decoration: BoxDecoration(border: Border(bottom: BorderSide(color: MFColors.line))),
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              if (above != null)
                Padding(
                  padding: const EdgeInsets.only(left: 34, bottom: 6),
                  child: Row(children: [
                    Icon(Icons.push_pin_rounded, size: 14, color: MFColors.textSoft),
                    const SizedBox(width: 10),
                    Text(above!, style: MFText.small),
                  ]),
                ),
              Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                leading,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Row(children: [
                      Expanded(
                        child: Text.rich(
                            TextSpan(children: [
                              TextSpan(
                                  text: name,
                                  style: TextStyle(
                                      fontWeight: FontWeight.w800, color: MFColors.text)),
                              TextSpan(text: '  $detail'),
                            ]),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(fontSize: 15, color: MFColors.textSoft)),
                      ),
                      trailing ?? const SizedBox(height: 32),
                    ]),
                    ...children,
                  ]),
                ),
              ]),
            ]),
          ),
        ),
      );
}

/// Izgaradaki küçük kare.
class PostTile extends StatelessWidget {
  final Post post;
  const PostTile({super.key, required this.post});
  @override
  Widget build(BuildContext context) => Semantics(
        button: true,
        label: '${postDate(post.at)} paylaşımı',
        child: GestureDetector(
          onTap: () => openPost(context, post),
          child: Stack(fit: StackFit.expand, children: [
            PostPhoto(postImages(context, post).first, decodeWidth: 400),
            if (post.photoCount > 1)
              Positioned(
                right: 6,
                top: 6,
                child: Icon(
                    post.isComparison ? Icons.compare_rounded : Icons.filter_none_rounded,
                    size: 18,
                    color: MFDark.text,
                    shadows: const [Shadow(blurRadius: 6)]),
              ),
          ]),
        ),
      );
}

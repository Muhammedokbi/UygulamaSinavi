import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/common.dart';
import 'post_card.dart';

/// Onay sorusunda gösterilen içerik: "Kartta fotoğraf, yazı, boy ve kilo var."
String sharedContent(Post p) {
  final parts = [
    if (p.photoCount == 1) 'fotoğraf',
    if (p.photoCount > 1) '${p.photoCount} fotoğraf',
    if (p.text.isNotEmpty) 'yazı',
    if (p.exercise.isNotEmpty) 'hareket',
    if (p.quoted != null) 'alıntılanan paylaşım',
    for (final (k, _) in p.stats) k[0].toLowerCase() + k.substring(1),
  ];
  if (parts.length < 2) return 'Kartta ${parts.join()} var.';
  return 'Kartta ${parts.take(parts.length - 1).join(', ')} ve ${parts.last} var.';
}

/// Gönderilecek resmi önce gösterir, sonra telefonun paylaşım ekranını açar.
Future<void> sharePost(BuildContext context, Post post) async {
  // Resim çizilmeden kart yakalanmasın.
  await Future.wait([
    for (final i in postImages(context, post)) precacheImage(i, context, onError: (_, _) {})
  ]);
  if (!context.mounted) return;
  await showModalBottomSheet<void>(
    context: context,
    backgroundColor: MFColors.bg,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _ShareSheet(post: post),
  );
}

class _ShareSheet extends StatefulWidget {
  final Post post;
  const _ShareSheet({required this.post});
  @override
  State<_ShareSheet> createState() => _ShareSheetState();
}

class _ShareSheetState extends State<_ShareSheet> {
  final _card = GlobalKey();
  bool _busy = false;
  String? _error;

  Future<void> _send() async {
    final ok = await confirm(context,
        title: 'Paylaşmak istediğine emin misin?',
        text: '${sharedContent(widget.post)} Bu telefondan çıkar ve seçtiğin kişiye ya da uygulamaya gider.',
        action: 'Evet, gönder');
    if (!ok || !mounted) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final box = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 1080 / box.size.width);
      final png = await image.toByteData(format: ui.ImageByteFormat.png);
      image.dispose();
      await SharePlus.instance.share(ShareParams(
        files: [XFile.fromData(png!.buffer.asUint8List(), mimeType: 'image/png')],
        fileNameOverrides: ['mentality-fit.png'],
      ));
      if (mounted) Navigator.pop(context);
    } catch (e) {
      debugPrint('Kart gönderilemedi: $e');
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'Paylaşım ekranı açılamadı. Bir daha dene.';
        });
      }
    }
  }

  static Widget _brand() => Padding(
        padding: const EdgeInsets.all(16),
        child: Row(children: [
          const SizedBox.square(dimension: 36, child: MFLogo()),
          const SizedBox(width: 10),
          Text('MENTALITY FIT',
              style: TextStyle(
                  fontSize: 16, fontWeight: FontWeight.w900, color: MFColors.text)),
        ]),
      );

  Widget _asCard() => ColoredBox(
        color: MFColors.surface,
        child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              _brand(),
              Padding(
                padding: const EdgeInsets.fromLTRB(16, 0, 16, 18),
                child: PostContent(post: widget.post, links: false, textSize: 18),
              ),
            ]),
      );

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: RepaintBoundary(key: _card, child: _asCard()),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Column(children: [
              Text(
                  _error ??
                      'Bu haliyle resim olarak gider. Kime gideceğini sonraki ekranda seçersin.',
                  style: MFText.muted),
              const SizedBox(height: 12),
              FilledButton.icon(
                onPressed: _busy ? null : _send,
                icon: const Icon(Icons.share_rounded),
                label: Text(_busy ? 'Hazırlanıyor' : 'Gönder'),
              ),
            ]),
          ),
        ]),
      );
}

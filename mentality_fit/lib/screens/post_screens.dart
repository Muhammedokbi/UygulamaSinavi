import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';
import 'package:share_plus/share_plus.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import 'workout_tab.dart' show fmtKg;

const _months = [
  'Ocak', 'Şubat', 'Mart', 'Nisan', 'Mayıs', 'Haziran', //
  'Temmuz', 'Ağustos', 'Eylül', 'Ekim', 'Kasım', 'Aralık'
];
String postDate(DateTime d) =>
    '${d.day} ${_months[d.month - 1]} ${d.year}, '
    '${d.hour.toString().padLeft(2, '0')}.${d.minute.toString().padLeft(2, '0')}';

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

ImageProvider? _imageOf(BuildContext context, Post p) {
  if (p.bytes != null) return MemoryImage(p.bytes!);
  final file = StoreScope.of(context).postPhoto(p);
  return file == null ? null : FileImage(file);
}

/// Paylaşımın fotoğrafı, yazısı ve bilgileri; akışta ve gönderilen kartta aynı.
class PostBody extends StatelessWidget {
  final Post post;
  const PostBody({super.key, required this.post});
  @override
  Widget build(BuildContext context) {
    final image = _imageOf(context, post);
    return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      if (image != null)
        ConstrainedBox(
          constraints: const BoxConstraints(maxHeight: 440),
          child: Image(
            image: image,
            width: double.infinity,
            fit: BoxFit.cover,
            semanticLabel: 'Paylaşılan fotoğraf',
            errorBuilder: (_, _, _) => Padding(
              padding: const EdgeInsets.all(16),
              child: Text('Fotoğraf açılamadı.', style: MFText.muted),
            ),
          ),
        ),
      Padding(
        padding: EdgeInsets.fromLTRB(16, post.hasPhoto ? 14 : 0, 16, 16),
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
    ]);
  }
}

/// Yeni paylaşım: yazı ve karta eklenecek bilgiler.
class ComposeScreen extends StatefulWidget {
  final Uint8List? photo;
  const ComposeScreen({super.key, this.photo});
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  final _text = TextEditingController();
  // Boy, kilo ve ülke ancak elle seçilirse karta girer.
  final _picked = {'Antrenman serisi', 'Su serisi'};
  bool _saving = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _save(AppStore store, List<(String, String)> stats) async {
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    try {
      await store.addPost(text: _text.text, photo: widget.photo, stats: stats);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Paylaşım kaydedilemedi: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Paylaşım kaydedilemedi. Telefonda yer olup olmadığına bak.')));
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final body = store.body;
    final country = store.listCountry;
    final all = [
      ('Antrenman serisi', '${store.streak} gün'),
      ('Su serisi', '${store.waterStreak} gün'),
      if (body != null) ('Boy', '${body.heightCm} cm'),
      if (body != null) ('Kilo', '${fmtKg(body.weightKg)} kg'),
      if (country != null) ('Ülke', countries[country]!),
    ];
    final ready = !_saving && (widget.photo != null || _text.text.trim().isNotEmpty);
    return Scaffold(
      appBar: AppBar(backgroundColor: MFColors.bg, title: const Text('Yeni paylaşım')),
      body: SafeArea(
        child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
          if (widget.photo != null) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(22),
              child: Image.memory(widget.photo!,
                  height: 300,
                  width: double.infinity,
                  fit: BoxFit.cover,
                  semanticLabel: 'Seçilen fotoğraf'),
            ),
            const SizedBox(height: 16),
          ],
          TextField(
            controller: _text,
            autofocus: widget.photo == null,
            onChanged: (_) => setState(() {}),
            minLines: widget.photo == null ? 5 : 2,
            maxLines: 8,
            maxLength: 500,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
                hintText: widget.photo == null
                    ? 'Bugün nasıl geçti?'
                    : 'Fotoğrafa bir yazı ekle (istersen)'),
          ),
          const SizedBox(height: 12),
          Text('Karta eklensin', style: MFText.heading),
          const SizedBox(height: 10),
          Wrap(spacing: 8, runSpacing: 4, children: [
            for (final (label, value) in all)
              FilterChip(
                label: Text('$label: $value'),
                selected: _picked.contains(label),
                onSelected: (on) =>
                    setState(() => on ? _picked.add(label) : _picked.remove(label)),
                selectedColor: MFColors.accent,
                backgroundColor: MFColors.surface,
                checkmarkColor: MFColors.onAccent,
                side: BorderSide.none,
                labelStyle: TextStyle(
                    fontWeight: FontWeight.w700,
                    color: _picked.contains(label) ? MFColors.onAccent : MFColors.text),
              ),
          ]),
          const SizedBox(height: 22),
          FilledButton(
            onPressed: ready
                ? () => _save(store, all.where((s) => _picked.contains(s.$1)).toList())
                : null,
            child: const Text('Medyaya ekle'),
          ),
          const SizedBox(height: 12),
          Text('Paylaşım bu telefonda durur. Başkasına ancak "Arkadaşlara gönder" ile gider.',
              style: MFText.muted),
        ]),
      ),
    );
  }
}

/// Gönderilecek kartı önce gösterir, sonra telefonun paylaşım ekranını açar.
Future<void> sharePost(BuildContext context, Post post) async {
  final image = _imageOf(context, post);
  if (image != null) await precacheImage(image, context, onError: (_, _) {});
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
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final box = _card.currentContext!.findRenderObject()! as RenderRepaintBoundary;
      final image = await box.toImage(pixelRatio: 3);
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

  @override
  Widget build(BuildContext context) => SafeArea(
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Flexible(
            child: SingleChildScrollView(
              padding: const EdgeInsets.symmetric(horizontal: 24),
              child: RepaintBoundary(
                key: _card,
                child: ColoredBox(
                  color: MFColors.surface,
                  child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Row(children: [
                        const SizedBox.square(dimension: 36, child: MFLogo()),
                        const SizedBox(width: 10),
                        Text('MENTALITY FIT',
                            style: TextStyle(
                                fontSize: 16,
                                fontWeight: FontWeight.w900,
                                color: MFColors.text)),
                      ]),
                    ),
                    PostBody(post: widget.post),
                  ]),
                ),
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(24, 16, 24, 16),
            child: Column(children: [
              Text(
                  _error ??
                      'Kart bu haliyle resim olarak gider. Kime gideceğini sonraki ekranda seçersin.',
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

import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart';
import '../theme.dart';
import '../widgets/avatar.dart';
import '../widgets/common.dart';
import 'post_card.dart';
import 'share_sheet.dart' show sharedContent;
import 'workout_tab.dart' show fmtKg;

/// Medya'ya eklenen her paylaşımdan önce sorulur.
Future<bool> confirmMedia(BuildContext context, Post post) => confirm(context,
    title: 'Paylaşmak istediğine emin misin?',
    text: '${sharedContent(post)} Medya bölümüne eklenir ve bu telefonda durur.',
    action: 'Evet, paylaş');

/// Uygulamanın herhangi bir yerinden Medya'ya paylaşım başlatır.
Future<void> shareToMedia(BuildContext context,
    {required String text,
    required String tag,
    List<(String, String)> stats = const [],
    List<Uint8List> photos = const [],
    String credit = ''}) async {
  final messenger = ScaffoldMessenger.of(context);
  final added = await Navigator.of(context, rootNavigator: true).push<bool>(MaterialPageRoute(
      builder: (_) => ComposeScreen(
          photos: photos, text: text, tag: tag, stats: stats, credit: credit)));
  if (added == true) {
    messenger.showSnackBar(
        const SnackBar(content: Text('Medyaya eklendi. Medya ve Liste bölümünde duruyor.')));
  }
}

/// Yeni paylaşım ya da ([edit] verilirse) var olanın yazısını ve bilgilerini düzenleme.
class ComposeScreen extends StatefulWidget {
  final List<Uint8List> photos;
  final Post? edit;

  /// Başka bölümden gelirken hazır yazı, bilgiler ve ilk fotoğrafın atıfı.
  final String text;
  final String tag;
  final List<(String, String)> stats;
  final String credit;
  const ComposeScreen(
      {super.key,
      this.photos = const [],
      this.edit,
      this.text = '',
      this.tag = '',
      this.stats = const [],
      this.credit = ''});
  @override
  State<ComposeScreen> createState() => _ComposeScreenState();
}

class _ComposeScreenState extends State<ComposeScreen> {
  late final _text = TextEditingController(text: widget.edit?.text ?? widget.text);
  late final _photos = [...widget.photos];
  // Boy, kilo ve ülke ancak elle seçilirse karta girer.
  late final _picked = widget.stats.isNotEmpty
      ? widget.stats.map((s) => s.$1).toSet()
      : widget.edit == null
      ? {'Antrenman serisi', 'Su serisi', 'Bugünkü antrenman'}
      : widget.edit!.stats.map((s) => s.$1).toSet();
  bool _saving = false;
  bool _touched = false;

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  Future<void> _addPhotos() async {
    final from = await askPhotoSource(context);
    if (from == null || !mounted) return;
    final more =
        await pickPhotos(context, from, mediaLimit: Post.maxPhotos - _photos.length);
    if (mounted && more.isNotEmpty) setState(() => _photos.addAll(more));
  }

  Future<void> _save(AppStore store, List<(String, String)> stats) async {
    if (widget.edit == null) {
      final ok = await confirmMedia(
          context, Post(at: DateTime.now(), text: _text.text.trim(), bytes: _photos, stats: stats));
      if (!ok || !mounted) return;
    }
    setState(() => _saving = true);
    final messenger = ScaffoldMessenger.of(context);
    final edit = widget.edit;
    try {
      edit == null
          ? await store.addPost(
              text: _text.text,
              photos: _photos,
              stats: stats,
              tag: widget.tag,
              // Atıf hazır fotoğrafa ait; o çıkarıldıysa yazılmaz.
              credit: widget.photos.isNotEmpty && _photos.contains(widget.photos.first)
                  ? widget.credit
                  : '')
          : await store.editPost(edit, text: _text.text, stats: stats);
      if (mounted) Navigator.pop(context, true);
    } catch (e) {
      debugPrint('Paylaşım kaydedilemedi: $e');
      messenger.showSnackBar(const SnackBar(
          content: Text('Paylaşım kaydedilemedi. Telefonda yer olup olmadığına bak.')));
      if (mounted) setState(() => _saving = false);
    }
  }

  List<(String, String)> _options(AppStore store) {
    final body = store.body;
    final country = store.listCountry;
    final today = store.todaySets;
    final old = widget.edit?.stats ?? widget.stats;
    return [
      ...old, // düzenlerken paylaşım günündeki değerler kalır
      for (final s in [
        if (today.isNotEmpty) ('Bugünkü antrenman', '${today.length} set'),
        if (store.kcalToday > 0) ('Bugünkü kalori', '${store.kcalToday} kcal'),
        ('Antrenman serisi', '${store.streak} gün'),
        ('Su serisi', '${store.waterStreak} gün'),
        if (body != null) ('Boy', '${body.heightCm} cm'),
        if (body != null) ('Kilo', '${fmtKg(body.weightKg)} kg'),
        if (country != null) ('Ülke', countries[country]!),
      ])
        if (!old.any((o) => o.$1 == s.$1)) s,
    ];
  }

  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final edit = widget.edit;
    final options = _options(store);
    final hasPhoto = _photos.isNotEmpty || (edit?.hasPhoto ?? false);
    final ready = !_saving && (hasPhoto || _text.text.trim().isNotEmpty);
    final dirty = _touched || (edit == null && _photos.isNotEmpty);
    return PopScope(
      canPop: !dirty || _saving,
      onPopInvokedWithResult: (done, _) async {
        if (done || _saving) return;
        final nav = Navigator.of(context);
        final ok = await confirm(context,
            title: edit == null ? 'Paylaşımdan vazgeçilsin mi?' : 'Değişiklikler bırakılsın mı?',
            text: edit == null
                ? 'Yazı ve seçilen fotoğraflar kaydedilmez.'
                : 'Paylaşım eski haliyle kalır.',
            action: edit == null ? 'Vazgeç' : 'Bırak',
            stay: 'Devam et');
        if (ok) nav.pop(false);
      },
      child: Scaffold(
        appBar: AppBar(
            backgroundColor: MFColors.bg,
            title: Text(edit == null ? 'Yeni paylaşım' : 'Paylaşımı düzenle')),
        body: SafeArea(
          child: ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 20), children: [
            if (edit != null && edit.hasPhoto) ...[
              ClipRRect(
                borderRadius: BorderRadius.circular(22),
                child: SizedBox(height: 260, child: PhotoCollage(post: edit)),
              ),
              const SizedBox(height: 16),
            ],
            if (_photos.isNotEmpty) ...[
              _photoRow(),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: _text,
              autofocus: !hasPhoto,
              onChanged: (_) => setState(() => _touched = true),
              minLines: hasPhoto ? 2 : 5,
              maxLines: 8,
              maxLength: 500,
              textCapitalization: TextCapitalization.sentences,
              decoration: InputDecoration(
                  hintText:
                      hasPhoto ? 'Fotoğrafa bir yazı ekle (istersen)' : 'Bugün nasıl geçti?'),
            ),
            if (edit == null && _photos.isEmpty)
              Align(
                alignment: Alignment.centerLeft,
                child: TextButton.icon(
                    onPressed: _addPhotos,
                    icon: const Icon(Icons.add_photo_alternate_rounded),
                    label: const Text('Fotoğraf da ekle')),
              ),
            const SizedBox(height: 12),
            Text('Karta eklensin', style: MFText.heading),
            const SizedBox(height: 10),
            Wrap(spacing: 8, runSpacing: 4, children: [
              for (final (label, value) in options)
                FilterChip(
                  label: Text('$label: $value'),
                  selected: _picked.contains(label),
                  onSelected: (on) => setState(() {
                    _touched = true;
                    on ? _picked.add(label) : _picked.remove(label);
                  }),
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
                  ? () =>
                      _save(store, options.where((s) => _picked.contains(s.$1)).toList())
                  : null,
              child: Text(_saving
                  ? 'Kaydediliyor'
                  : edit == null
                      ? 'Medyaya ekle'
                      : 'Kaydet'),
            ),
            const SizedBox(height: 12),
            Text('Paylaşım bu telefonda durur. Başkasına ancak "Arkadaşlara gönder" ile gider.',
                style: MFText.muted),
          ]),
        ),
      ),
    );
  }

  Widget _photoRow() {
    final full = _photos.length >= Post.maxPhotos;
    final single = _photos.length == 1;
    return SizedBox(
      height: 220,
      child: ListView(scrollDirection: Axis.horizontal, children: [
        for (final (i, b) in _photos.indexed)
          Padding(
            padding: const EdgeInsets.only(right: 10),
            child: ClipRRect(
              borderRadius: BorderRadius.circular(20),
              child: SizedBox(
                width: single ? 240 : 170,
                child: Stack(fit: StackFit.expand, children: [
                  PostPhoto(MemoryImage(b), decodeWidth: 720),
                  Positioned(
                    right: 6,
                    top: 6,
                    child: IconButton(
                      tooltip: 'Fotoğrafı çıkar',
                      style: IconButton.styleFrom(backgroundColor: MFDark.bg),
                      onPressed: () => setState(() {
                        _touched = true;
                        _photos.removeAt(i);
                      }),
                      icon: const Icon(Icons.close_rounded, size: 20, color: MFDark.text),
                    ),
                  ),
                ]),
              ),
            ),
          ),
        if (!full)
          Material(
            color: MFColors.surface,
            borderRadius: BorderRadius.circular(20),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              onTap: _addPhotos,
              child: SizedBox(
                width: 100,
                child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                  const Icon(Icons.add_photo_alternate_rounded,
                      size: 32, color: MFColors.bright),
                  const SizedBox(height: 6),
                  Text('${_photos.length} / ${Post.maxPhotos}', style: MFText.small),
                ]),
              ),
            ),
          ),
      ]),
    );
  }
}

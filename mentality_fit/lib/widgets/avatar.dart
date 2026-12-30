import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../data/topluluk.dart' show Post;
import '../theme.dart';

/// Profil fotoğrafı; yoksa adın ilk harfi.
class Avatar extends StatelessWidget {
  final double size;
  const Avatar({super.key, required this.size});
  @override
  Widget build(BuildContext context) {
    final store = StoreScope.of(context);
    final photo = store.photo;
    final letter = Text(store.profile.name.characters.first.toUpperCase(),
        style: TextStyle(
            fontSize: size * .45, fontWeight: FontWeight.w900, color: MFColors.onAccent));
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      clipBehavior: Clip.antiAlias,
      decoration: const BoxDecoration(color: MFColors.accent, shape: BoxShape.circle),
      child: photo == null
          ? letter
          : Image.memory(photo,
              width: size,
              height: size,
              fit: BoxFit.cover,
              gaplessPlayback: true,
              errorBuilder: (_, _, _) => letter),
    );
  }
}

/// Fotoğraf çekme, galeriden seçme ve kaldırma seçenekleri.
Future<void> changePhoto(BuildContext context) async {
  final store = StoreScope.of(context);
  final from = await askPhotoSource(context, canRemove: store.photo != null);
  if (from == null || !context.mounted) return;
  if (from == 'remove') return store.setPhoto(null);
  final photos = await pickPhotos(context, from);
  if (photos.isNotEmpty) await store.setPhoto(photos.first);
}

/// 'gallery', 'camera', 'remove' ya da null (vazgeçildi).
Future<String?> askPhotoSource(BuildContext context, {bool canRemove = false}) =>
    askOption(context, options: [
      (Icons.photo_library_rounded, 'Galeriden seç', 'gallery'),
      (Icons.photo_camera_rounded, 'Fotoğraf çek', 'camera'),
      if (canRemove) (Icons.delete_outline_rounded, 'Fotoğrafı kaldır', 'remove'),
    ]);

/// Alttan açılan kısa seçenek listesi.
Future<String?> askOption(BuildContext context,
        {String? title, required List<(IconData, String, String)> options}) =>
    showModalBottomSheet<String>(
      context: context,
      backgroundColor: MFColors.bg,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (c) => SafeArea(
        child: SingleChildScrollView(
            child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const SizedBox(height: 12),
              if (title != null)
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 8),
                  child: Text(title, style: MFText.title),
                ),
              for (final (icon, text, value) in options)
                ListTile(
                  leading: Icon(icon, color: MFColors.bright),
                  title: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
                  onTap: () => Navigator.pop(c, value),
                ),
              const SizedBox(height: 12),
            ])),
      ),
    );

/// Seçilen fotoğraflar küçültülmüş gelir; vazgeçilirse ya da alınamazsa liste boştur.
/// [mediaLimit] medya için en çok kaç fotoğraf seçileceği; verilmezse profil fotoğrafıdır.
Future<List<Uint8List>> pickPhotos(BuildContext context, String from, {int? mediaLimit}) async {
  final store = StoreScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  final media = mediaLimit != null;
  final side = media ? 1440.0 : 640.0;
  try {
    await store.markPicking(media: media);
    final picker = ImagePicker();
    if (media && from == 'gallery') {
      final files = await picker.pickMultiImage(
          maxWidth: side, maxHeight: side, imageQuality: 88, limit: mediaLimit);
      // Eski Android sürümlerinde seçici sınırı uygulamıyor.
      if (files.length > mediaLimit) {
        messenger.showSnackBar(SnackBar(
            content: Text('Bir paylaşıma en çok ${Post.maxPhotos} fotoğraf sığıyor, '
                'ilk $mediaLimit tanesi alındı.')));
      }
      return [for (final f in files.take(mediaLimit)) await f.readAsBytes()];
    }
    final file = await picker.pickImage(
        source: from == 'camera' ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: media ? CameraDevice.rear : CameraDevice.front,
        maxWidth: side,
        maxHeight: side,
        imageQuality: 88);
    return [if (file != null) await file.readAsBytes()];
  } on PlatformException catch (e) {
    messenger.showSnackBar(SnackBar(
        content: Text(e.code == 'camera_access_denied'
            ? 'Kamera izni verilmedi. Telefon ayarlarından açılabilir.'
            : 'Fotoğraf alınamadı.')));
    return [];
  }
}

/// Fotoğraf seçilirken Android uygulamayı kapattıysa seçilen fotoğrafı geri alır.
Future<void> recoverPhoto(AppStore store) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final files = (await ImagePicker().retrieveLostData()).files ?? const [];
    if (files.isEmpty || !store.signedIn || store.pickingForScan) return;
    final photos = [for (final f in files.take(Post.maxPhotos)) await f.readAsBytes()];
    store.pickingForMedia ? store.setDraftPhotos(photos) : await store.setPhoto(photos.first);
  } catch (e) {
    debugPrint('Kayıp fotoğraf alınamadı: $e');
  }
}

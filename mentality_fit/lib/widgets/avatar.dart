import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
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
  final messenger = ScaffoldMessenger.of(context);
  Widget row(BuildContext c, IconData icon, String text, String value) => ListTile(
        leading: Icon(icon, color: MFColors.bright),
        title: Text(text, style: const TextStyle(fontWeight: FontWeight.w700)),
        onTap: () => Navigator.pop(c, value),
      );
  final pick = await showModalBottomSheet<String>(
    context: context,
    backgroundColor: MFColors.bg,
    builder: (c) => SafeArea(
      child: Column(mainAxisSize: MainAxisSize.min, children: [
        const SizedBox(height: 12),
        row(c, Icons.photo_library_rounded, 'Galeriden seç', 'gallery'),
        row(c, Icons.photo_camera_rounded, 'Fotoğraf çek', 'camera'),
        if (store.photo != null)
          row(c, Icons.delete_outline_rounded, 'Fotoğrafı kaldır', 'remove'),
        const SizedBox(height: 12),
      ]),
    ),
  );
  if (pick == null) return;
  if (pick == 'remove') return store.setPhoto(null);
  try {
    final file = await ImagePicker().pickImage(
        source: pick == 'camera' ? ImageSource.camera : ImageSource.gallery,
        preferredCameraDevice: CameraDevice.front,
        maxWidth: 640,
        maxHeight: 640,
        imageQuality: 88);
    if (file != null) await store.setPhoto(await file.readAsBytes());
  } on PlatformException catch (e) {
    messenger.showSnackBar(SnackBar(
        content: Text(e.code == 'camera_access_denied'
            ? 'Kamera izni verilmedi. Telefon ayarlarından açılabilir.'
            : 'Fotoğraf alınamadı.')));
  }
}

/// Fotoğraf seçilirken Android uygulamayı kapattıysa seçilen fotoğrafı geri alır.
Future<void> recoverPhoto(AppStore store) async {
  if (kIsWeb || defaultTargetPlatform != TargetPlatform.android) return;
  try {
    final file = (await ImagePicker().retrieveLostData()).file;
    if (file != null && store.signedIn) await store.setPhoto(await file.readAsBytes());
  } catch (e) {
    debugPrint('Kayıp fotoğraf alınamadı: $e');
  }
}

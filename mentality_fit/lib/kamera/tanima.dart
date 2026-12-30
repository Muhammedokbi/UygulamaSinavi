import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';

import '../data/store.dart';
import '../widgets/avatar.dart' show askPhotoSource;

/// Telefondaki tanıma: tabak ve yemek modelleri, yazı okuma.
class Tanima {
  static const _kanal = MethodChannel('mentality_fit/tanima');

  /// Tabak modelinin sınıf başına piksel sayısı.
  static Future<List<int>> tabak(String yol) async =>
      (await _kanal.invokeListMethod<int>('tabak', yol))!;

  /// Türk yemekleri modelinin puanları; model inmemişse boş.
  static Future<List<double>> yemek(String yol) async =>
      (await modelDurumu()).hazir ? (await _kanal.invokeListMethod<double>('yemek', yol))! : const [];

  static Future<String> yazi(String yol) async =>
      (await _kanal.invokeMethod<String>('yazi', yol))!;

  static Future<({bool hazir, bool iniyor, double oran, String? hata})> modelDurumu() async {
    try {
      final m = (await _kanal.invokeMapMethod<String, dynamic>('modelDurumu'))!;
      return (
        hazir: m['durum'] == 'hazir',
        iniyor: m['durum'] == 'iniyor',
        oran: (m['oran'] as num).toDouble(),
        hata: m['hata'] as String?
      );
    } on MissingPluginException {
      return (hazir: false, iniyor: false, oran: 0.0, hata: null);
    }
  }

  static Future<void> modelIndir() => _kanal.invokeMethod('modelIndir');
  static Future<bool> baglantiAc(Uri u) async =>
      await _kanal.invokeMethod<bool>('baglantiAc', '$u') ?? false;
}

/// Taranacak fotoğrafların dosya yolları; vazgeçilirse boş.
Future<List<String>> taramaFotosu(BuildContext context, {bool cok = false}) async {
  final nereden = await askPhotoSource(context);
  if (nereden == null || !context.mounted) return const [];
  final store = StoreScope.of(context);
  final messenger = ScaffoldMessenger.of(context);
  const boy = 2400.0; // fişteki küçük yazılar okunabilsin
  try {
    await store.markPicking(scan: true);
    final p = ImagePicker();
    if (cok && nereden == 'gallery') {
      final f = await p.pickMultiImage(maxWidth: boy, maxHeight: boy, imageQuality: 90, limit: 6);
      return [for (final x in f.take(6)) x.path];
    }
    final f = await p.pickImage(
        source: nereden == 'camera' ? ImageSource.camera : ImageSource.gallery,
        maxWidth: boy,
        maxHeight: boy,
        imageQuality: 90);
    return [?f?.path];
  } on PlatformException catch (e) {
    messenger.showSnackBar(SnackBar(
        content: Text(e.code == 'camera_access_denied'
            ? 'Kamera izni verilmedi. Telefon ayarlarından açılabilir.'
            : 'Fotoğraf alınamadı.')));
    return const [];
  }
}

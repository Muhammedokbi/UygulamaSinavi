import 'dart:convert';

import 'package:http/http.dart' as http;

import 'besin.dart';

/// Open Food Facts'teki ürün: besin değerleri yoksa [besin] null, yalnızca ad bilinir.
typedef BulunanUrun = ({String ad, Besin? besin});

/// Barkodu Open Food Facts'te arar; yalnızca barkod gönderilir. Kayıt yoksa null.
Future<BulunanUrun?> urunAra(String gtin, {http.Client? istemci}) async {
  final c = istemci ?? http.Client();
  try {
    final r = await c.get(
        Uri.https('world.openfoodfacts.org', '/api/v2/product/$gtin.json',
            {'fields': 'product_name,product_name_tr,brands,nutriments,serving_quantity,quantity'}),
        headers: {'User-Agent': 'FitnessApp/1.6'}).timeout(const Duration(seconds: 15));
    if (r.statusCode == 404) return null;
    if (r.statusCode != 200) throw http.ClientException('HTTP ${r.statusCode}');
    return urunOku(jsonDecode(utf8.decode(r.bodyBytes)) as Map<String, dynamic>);
  } finally {
    if (istemci == null) c.close();
  }
}

BulunanUrun? urunOku(Map<String, dynamic> j) {
  final p = j['product'];
  if (p is! Map<String, dynamic>) return null;
  String yazi(String k) => p[k] is String ? (p[k] as String).trim() : '';
  final urun = yazi('product_name_tr').isNotEmpty ? yazi('product_name_tr') : yazi('product_name');
  final marka = yazi('brands').split(',').first.trim();
  final ad = urun.toLowerCase().contains(marka.toLowerCase()) ? urun : '$marka $urun'.trim();
  final n = p['nutriments'] is Map ? p['nutriments'] as Map : const {};
  double? sayi(Object? v) => switch (v) { num x => x.toDouble(), String s => double.tryParse(s), _ => null };
  final kj = sayi(n['energy_100g']);
  final kcal = sayi(n['energy-kcal_100g']) ?? (kj == null ? null : kj / 4.184);
  if (ad.isEmpty && kcal == null) return null;
  final adi = ad.isEmpty ? 'Adsız ürün' : ad;
  // 100 gramda 900 kcal'den fazlası olamaz, kayıt yanlış girilmiştir.
  if (kcal == null || kcal < 0 || kcal > 905) return (ad: adi, besin: null);
  double g(String k) => (sayi(n['${k}_100g']) ?? 0).clamp(0, 100).toDouble();
  final porsiyon = sayi(p['serving_quantity'])?.round() ?? 100;
  return (
    ad: adi,
    besin: Besin(adi, porsiyon.clamp(1, 1000), kcal, g('proteins'), g('carbohydrates'), g('fat'),
        sivi: RegExp(r'\d\s*(ml|cl|l|lt)\b', caseSensitive: false).hasMatch(yazi('quantity')))
  );
}

import 'dart:convert';

import 'package:flutter/services.dart';

import '../data/oto_takip.dart';
import '../data/rep_counter.dart' show Sayac;
import '../data/store.dart' show Exercise;

/// 3D karakterin bir hareketi: hangi animasyon, çalışan kaslar, sık hatalar.
/// `hareket/uret.py` üretir (assets/hareket/bilgi.json).
class KarakterBilgisi {
  KarakterBilgisi.fromJson(Map<String, dynamic> j)
      : ad = j['r'] as String,
        sure = Duration(milliseconds: ((j['d'] as num) * 1000).round()),
        kaslar = [for (final k in j['k'] as List) (k[0] as String, (k[1] as num).toDouble())],
        hatalar = [for (final h in j['h'] as List) (h[0] as String, h[1] as int)];

  final String ad;
  final Duration sure;

  /// Kasın adı ve 0-1 arası yükü, çoktan aza.
  final List<(String, double)> kaslar;

  /// Hatanın açıklaması ve modeldeki sırası.
  final List<(String, int)> hatalar;

  String get resim => 'assets/hareket/$ad.webp';
}

Map<String, KarakterBilgisi> _hepsi = const {};
Map<String, OtoTarif> _tarifler = const {};

/// Hareketin kamera sayacı (bkz. oto_takip.dart).
({Sayac Function() yap, bool ayrinti}) kameraTakibi(Exercise e) =>
    takipFor(e.id, e.pattern, timed: e.timed, tarif: _tarifler[karakterOf(e)?.ad]);

Future<void> karakterleriYukle() async {
  if (_hepsi.isNotEmpty) return;
  final j = jsonDecode(await rootBundle.loadString('assets/hareket/bilgi.json')) as Map<String, dynamic>;
  final t = jsonDecode(await rootBundle.loadString('assets/hareket/takip.json')) as Map<String, dynamic>;
  _tarifler = t.map((k, v) => MapEntry(k, OtoTarif.fromJson(v as List)));
  _hepsi = j.map((k, v) => MapEntry(k, KarakterBilgisi.fromJson(v as Map<String, dynamic>)));
}

const _kendiEkipmani = {
  'ohp': 'b', 'bench': 'b', 'squat': 'b', 'deadlift': 'b', 'row': 'b', 'curl': 'd', //
};

KarakterBilgisi? karakterOf(Exercise e) =>
    _hepsi['${e.pattern}|${e.gear ?? _kendiEkipmani[e.pattern] ?? ''}'];

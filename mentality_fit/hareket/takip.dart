// Karakterin eklem yerlerinden (test/veri/noktalar.json) kamera tariflerini çıkarır.
// mentality_fit klasöründe: dart run hareket/takip.dart
import 'dart:convert';
import 'dart:io';

import 'package:mentality_fit/data/oto_takip.dart';
import 'package:mentality_fit/data/rep_counter.dart';

void main() {
  final veri = jsonDecode(File('test/veri/noktalar.json').readAsStringSync()) as Map<String, dynamic>;
  final out = <String, Object>{};
  veri.forEach((ad, h) {
    final kareler = [
      for (final k in (h as Map)['k'] as List)
        {
          for (final (i, j) in _sira.indexed)
            j: Lm(0, 0, 1, (
              (k[i * 3] as num) / 100, (k[i * 3 + 1] as num) / 100, (k[i * 3 + 2] as num) / 100))
        }
    ];
    final t = OtoTarif.cikar(kareler);
    if (t != null) out[ad] = t.toJson();
    stdout.writeln('$ad ${t?.toJson()}');
  });
  File('assets/hareket/takip.json').writeAsStringSync(jsonEncode(out));
}

const _sira = J.values;

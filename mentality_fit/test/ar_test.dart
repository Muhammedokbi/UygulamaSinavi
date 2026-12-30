import 'dart:math' as math;

import 'package:flutter_test/flutter_test.dart';
import 'package:mentality_fit/hareket/ar_hesap.dart';

/// Dünya noktasının ekrandaki yeri (0-1).
(double, double, double) ekranda(ArHesap h, double x, double y, double z) {
  List<double> carp(List<double> m, List<double> v) =>
      [for (var r = 0; r < 4; r++) m[r] * v[0] + m[4 + r] * v[1] + m[8 + r] * v[2] + m[12 + r] * v[3]];
  final p = carp(h.izdusum, carp(h.gorunum, [x, y, z, 1]));
  return ((p[0] / p[3] + 1) / 2, (1 - p[1] / p[3]) / 2, p[3]);
}

/// Dik tutulan, kuzeyden [yaw] kadar sağa dönmüş, [egim] kadar yere eğilmiş telefon.
List<double> telefon(double yaw, double egim) {
  final cy = math.cos(yaw), sy = math.sin(yaw), ce = math.cos(egim), se = math.sin(egim);
  final sag = [cy, -sy, 0.0];
  final ileri = [sy * ce, cy * ce, -se];
  final ust = [sy * se, cy * se, ce];
  return [for (var i = 0; i < 3; i++) ...[sag[i], ust[i], -ileri[i]]];
}

void main() {
  test('Karakter dokunulan zemine konur ve kameraya bakar', () {
    final h = ArHesap(dikGorus: 65 * math.pi / 180, oran: .46);
    for (final yaw in [0.0, 1.0, 2.5, -2.0]) {
      h
        ..dondur(telefon(yaw, .45))
        ..yerlestir(.6, .55);
      final (x, y, w) = ekranda(h, h.x, 0, h.z);
      expect(x, closeTo(.6, 1e-6));
      expect(y, closeTo(.55, 1e-6));
      expect(w, greaterThan(0));
      // Karakterden kameraya bakan yön.
      expect(math.sin(h.yon) * -h.x + math.cos(h.yon) * -h.z, closeTo(math.sqrt(h.x * h.x + h.z * h.z), 1e-6));
      // Başı ayağının üstünde görünür.
      expect(ekranda(h, h.x, 1.7, h.z).$2, lessThan(y));
    }
  });

  test('Telefon sağa dönünce karakter ekranda sola kayar', () {
    final h = ArHesap(dikGorus: 65 * math.pi / 180, oran: .46)
      ..dondur(telefon(0, .3))
      ..yerlestir(.5, .6);
    final once = ekranda(h, h.x, 0, h.z).$1;
    h.dondur(telefon(.1, .3));
    expect(ekranda(h, h.x, 0, h.z).$1, lessThan(once));
  });

  test('Ufka ya da çok yakına dokununca makul uzaklıkta durur', () {
    final h = ArHesap(dikGorus: 65 * math.pi / 180, oran: .46)..dondur(telefon(0, 0));
    h.yerlestir(.5, .2);
    expect(math.sqrt(h.x * h.x + h.z * h.z), closeTo(2.6, 1e-6));
    h
      ..dondur(telefon(0, 1.2))
      ..yerlestir(.5, .9);
    expect(math.sqrt(h.x * h.x + h.z * h.z), closeTo(1.5, 1e-6));
  });
}

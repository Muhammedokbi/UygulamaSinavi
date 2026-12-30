import 'dart:math' as math;

/// ARCore olmayan telefonlar için: telefonun yönünden kameranın yeri ve
/// karakterin duracağı nokta. Dünya: Y yukarı, zemin y=0, ölçü metre.
class ArHesap {
  ArHesap({required this.dikGorus, required this.oran});

  /// Düşey görüş açısı (radyan) ve ekranın en/boy oranı.
  final double dikGorus, oran;

  /// Telefonun elde tutulduğu yükseklik; zemin bu varsayımla bulunur.
  static const goz = 1.4;

  /// Kameranın sağ, üst ve arka yönleri (dünyada).
  List<double> _sag = const [1, 0, 0], _ust = const [0, 1, 0], _arka = const [0, 0, 1];

  double x = 0, z = -2.6, yon = 0;

  /// [r]: Android dönüş matrisi (satır sıralı; X doğu, Y kuzey, Z yukarı).
  void dondur(List<double> r) {
    // (doğu, kuzey, yukarı) -> (x, y yukarı, z güney)
    List<double> sutun(int i) => [r[i], r[6 + i], -r[3 + i]];
    _sag = sutun(0);
    _ust = sutun(1);
    _arka = sutun(2);
  }

  /// Karakteri ekrandaki noktanın (0-1) gösterdiği zemine koyar, 1,5-4 metre arasında.
  void yerlestir(double ex, double ey) {
    final ty = math.tan(dikGorus / 2), a = (ex * 2 - 1) * ty * oran, b = (1 - ey * 2) * ty;
    final d = [for (var i = 0; i < 3; i++) -_arka[i] + _sag[i] * a + _ust[i] * b];
    final yatay = math.sqrt(d[0] * d[0] + d[2] * d[2]);
    if (yatay < 1e-6) return;
    final uzaklik = d[1] < -0.05 ? (goz / -d[1] * yatay).clamp(1.5, 4.0) : 2.6;
    x = d[0] / yatay * uzaklik;
    z = d[2] / yatay * uzaklik;
    yon = math.atan2(-x, -z);
  }

  /// Dünyadan kameraya matris, sütun sıralı.
  List<double> get gorunum => [
        for (var i = 0; i < 3; i++) ...[_sag[i], _ust[i], _arka[i], 0],
        -_sag[1] * goz, -_ust[1] * goz, -_arka[1] * goz, 1,
      ];

  List<double> get izdusum {
    const n = 0.1, f = 30.0;
    final t = 1 / math.tan(dikGorus / 2);
    return [t / oran, 0, 0, 0, 0, t, 0, 0, 0, 0, (f + n) / (n - f), -1, 0, 0, 2 * f * n / (n - f), 0];
  }

  String get js => 'MF.ar(${_yaz(gorunum)},${_yaz(izdusum)},$x,0,$z,$yon)';

  static String _yaz(List<double> m) => '[${m.map((v) => v.toStringAsFixed(6)).join(',')}]';
}

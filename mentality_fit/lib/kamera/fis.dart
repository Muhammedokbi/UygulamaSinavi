import 'malzeme.dart' show sade;

const marketler = [
  'BİM', 'A101', 'ŞOK', 'Migros', 'CarrefourSA', 'File', 'Tarım Kredi', 'Metro', 'Hakmar', 'Diğer', //
];

/// Fişte okunan bir ürün satırı.
class FisSatiri {
  String ad;

  /// Kuruş.
  int tutar;

  /// Dolaptaki karşılığı; yoksa null.
  String? malzeme;
  bool al = true;
  FisSatiri(this.ad, this.tutar, [this.malzeme]);
}

/// Kaydedilen alışveriş.
class Alisveris {
  final DateTime at;
  final String market;

  /// Kuruş.
  final int toplam;
  final List<(String, int)> urunler;
  const Alisveris(this.at, this.market, this.toplam, this.urunler);
  Map<String, dynamic> toJson() => {
        't': at.millisecondsSinceEpoch,
        'm': market,
        'k': toplam,
        'u': [
          for (final (a, k) in urunler) [a, k]
        ],
      };
  factory Alisveris.fromJson(Map<String, dynamic> j) => Alisveris(
      DateTime.fromMillisecondsSinceEpoch(j['t'] as int), j['m'] as String, j['k'] as int, [
        for (final u in j['u'] as List) ((u as List)[0] as String, u[1] as int),
      ]);
}

class Fis {
  final String? market;
  final DateTime? tarih;
  final int? toplam;
  final List<FisSatiri> satirlar;
  const Fis(this.market, this.tarih, this.toplam, this.satirlar);
}

final _para = RegExp(r'(?:^|[\s*₺xX])(\d{1,3}(?:\.\d{3})+|\d{1,6})\s?[,.]\s?(\d{2})\s*(?:TL|₺|[A-Z]{1,2})?\s*$');
final _degil = RegExp(r'^(ara toplam|toplam|topkdv|kdv|tutar|nakit|kredi|banka|para ustu|indirim|iskonto|kart|odeme|'
    r'odenecek|genel toplam|puan|pos|fis|total|kampanya|iade|money|kazanc|yuvarlama|visa|master|troy|matrah|kasiyer|'
    r'tarih|saat|vergi|mersis|onay|bakiye|avantaj|alisveris)\b|\bindirim|\biskonto|kdv');
final _adet = RegExp(r'^\d+(?:[.,]\d+)?\s*(?:adet|ad|kg|gr?)?\s*[xX*]\s*(\d+[.,]\d{2}\b|$)', caseSensitive: false);

/// Okunan fiş yazısını ayırır. Satırlar "ürün ... fiyat" biçiminde beklenir.
Fis fisOku(String yazi, String? Function(String) malzeme) {
  final satirlar = <FisSatiri>[];
  int? toplam;
  String? market;
  String oncekiAd = '';
  for (final ham in yazi.split('\n')) {
    final s = ham.trim(), n = sade(s);
    if (n.isEmpty) continue;
    if (market == null) {
      final b = ' $n ';
      for (final m in marketler.take(marketler.length - 1)) {
        if (b.contains(' ${sade(m)} ')) {
          market = m;
          break;
        }
      }
    }
    final p = _para.firstMatch(s);
    final tutar = p == null ? null : int.parse('${p[1]!.replaceAll('.', '')}${p[2]}');
    if (RegExp(r'^(genel )?(toplam|top|odenecek|total)\b').hasMatch(n) && !n.contains('kdv')) {
      if (tutar != null) toplam = tutar;
      continue;
    }
    if (_degil.hasMatch(n)) continue;
    if (tutar == null) {
      // Uzun adlarda fiyat alt satıra düşebiliyor: "2 AD x 12,50   25,00".
      oncekiAd = RegExp('[a-z]{3}').hasMatch(n) && !RegExp(r'\d{6}|\d\d[./:]\d\d').hasMatch(s) ? s : '';
      continue;
    }
    final bas = s.substring(0, p!.start).trim();
    if (bas.endsWith('-') || tutar <= 0) continue;
    // Yalnızca birim fiyat yazan satır ("2 AD x 12,50") ürün değildir.
    final adet = _adet.firstMatch(bas);
    if (adet != null && adet[1]!.isEmpty) continue;
    var ad = bas.replaceFirst(RegExp(r'\s*%\s*\d+\s*$'), '').replaceFirst(RegExp(r'^\d{8,14}\s+'), '').trim();
    if (!RegExp('[a-z]{2}').hasMatch(sade(ad)) || adet != null) ad = oncekiAd;
    oncekiAd = '';
    ad = ad.replaceAll(RegExp(r'[*₺]+$'), '').trim();
    if (ad.isEmpty) continue;
    satirlar.add(FisSatiri(ad, tutar, malzeme(ad)));
  }
  return Fis(market, _tarih(yazi), toplam, satirlar);
}

DateTime? _tarih(String yazi) {
  for (final m in RegExp(r'(\d{1,2})\s?[./-]\s?(\d{1,2})\s?[./-]\s?(20\d{2}|\d{2})\b').allMatches(yazi)) {
    final g = int.parse(m[1]!), a = int.parse(m[2]!);
    var y = int.parse(m[3]!);
    if (y < 100) y += 2000;
    final d = DateTime(y, a, g);
    if (d.day == g && d.month == a && !d.isAfter(DateTime.now()) && y >= 2020) return d;
  }
  return null;
}

String tl(int kurus) {
  final lira = '${kurus ~/ 100}'.replaceAllMapped(RegExp(r'(\d)(?=(\d{3})+$)'), (m) => '${m[1]}.');
  return '$lira,${(kurus % 100).toString().padLeft(2, '0')} TL';
}

/// Barkod ya da karekodun içeriği.
sealed class Kod {
  const Kod();

  /// EAN, UPC, GS1 karekodu ya da ürün bağlantısı ürün sayılır; diğerleri yazı.
  factory Kod.oku(String ham) {
    final s = ham.trim();
    if (RegExp(r'^\d+$').hasMatch(s) && gtinGecerli(s)) return UrunKodu(s);
    final gs = RegExp(r'^(?:\]d2|\]Q3|\x1d)?\(?01\)?(\d{14})').firstMatch(s) ??
        RegExp(r'^https?://\S+/01/(\d{8,14})(?:[/?]|$)').firstMatch(s);
    if (gs != null && gtinGecerli(gs[1]!)) return UrunKodu(gs[1]!);
    return YaziKodu(s);
  }
}

class UrunKodu extends Kod {
  final String gtin;
  // 14 haneli koddaki baştaki sıfır, paketin üstündeki 13 haneli barkoddur.
  UrunKodu(String s) : gtin = s.length == 14 && s.startsWith('0') ? s.substring(1) : s;
}

class YaziKodu extends Kod {
  final String yazi;
  const YaziKodu(this.yazi);
  Uri? get baglanti {
    final u = Uri.tryParse(yazi);
    return u != null && (u.scheme == 'http' || u.scheme == 'https') && u.host.isNotEmpty ? u : null;
  }
}

/// Barkodun son hanesi, diğerlerinden hesaplanan denetim hanesidir.
bool gtinGecerli(String s) {
  if (!const {8, 12, 13, 14}.contains(s.length)) return false;
  var t = 0;
  for (var i = 0; i < s.length - 1; i++) {
    t += int.parse(s[s.length - 2 - i]) * (i.isEven ? 3 : 1);
  }
  return (10 - t % 10) % 10 == int.parse(s[s.length - 1]);
}

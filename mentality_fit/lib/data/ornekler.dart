import 'package:flutter/painting.dart' show Color;

import 'topluluk.dart';

/// Medya'nın dolu halini gösteren uydurma sporcular, paylaşımlar, yazışmalar ve
/// sıralama. Gerçek kişi değiller; ekranda "Örnek" diye yazılır ve gizlenebilirler.
class OrnekKisi {
  final String id;
  final String ad;
  final Color renk;
  const OrnekKisi(this.id, this.ad, this.renk);
  String get handle => '@ornek_$id';
}

const _siyah = Color(0xFF1A1A1A), _gri = Color(0xFF5A5A5A), _koyu = Color(0xFF8E0000);

const ornekKisiler = <String, OrnekKisi>{
  'deniz': OrnekKisi('deniz', 'Deniz', _siyah),
  'ece': OrnekKisi('ece', 'Ece', _koyu),
  'kaan': OrnekKisi('kaan', 'Kaan', _gri),
  'umut': OrnekKisi('umut', 'Umut', _siyah),
  'ada': OrnekKisi('ada', 'Ada', _koyu),
};

class OrnekPaylasim {
  final String id;
  final String kisi;

  /// Kaç dakika önce paylaşılmış görünür.
  final int dakika;
  final Post _post;
  final int begeni;
  final int alinti;
  final List<(String, String)> yanitlar; // (kişi, yazı)
  const OrnekPaylasim(this.id, this.kisi, this.dakika, this._post,
      {this.begeni = 0, this.alinti = 0, this.yanitlar = const []});

  DateTime get at => DateTime.now().subtract(Duration(minutes: dakika));
  Post get post => _post;
}

final _t = DateTime(2000); // örneklerin zamanı [OrnekPaylasim.dakika]'dan gelir

final ornekPaylasimlar = <OrnekPaylasim>[
  OrnekPaylasim(
      'p1',
      'deniz',
      24,
      Post(
          at: _t,
          tag: 'antrenman',
          exercise: 'pushup',
          text: 'Sabah şınavı bitti. Geçen ay 8 tekrarda kalıyordum, bugün 20! #şınav',
          stats: const [('Set', '5'), ('Tekrar', '92'), ('Seri', '21 gün')]),
      begeni: 48,
      alinti: 3,
      yanitlar: const [
        ('ece', 'Helal! Araları kaç saniye tutuyorsun?'),
        ('deniz', '60 saniye. Son sette 90\'a çıkıyorum.'),
        ('ada', 'Yarın ben de deniyorum.'),
      ]),
  OrnekPaylasim(
      'p2',
      'ada',
      130,
      Post(
          at: _t,
          tag: 'yemek',
          assets: const ['assets/kamera/yulaf.webp'],
          text: 'Koşu öncesi yulaf, yoğurt ve orman meyvesi. #kahvaltı',
          stats: const [('Kalori', '390 kcal'), ('Protein', '19 g')]),
      begeni: 31,
      yanitlar: const [('kaan', 'Kaç saat önce yiyorsun?'), ('ada', 'Bir buçuk saat önce.')]),
  OrnekPaylasim(
      'p3',
      'kaan',
      300,
      Post(
          at: _t,
          tag: 'antrenman',
          exercise: 'airsquat',
          text: 'Bacak günü. Merdivenler artık düşmanım #bacak',
          stats: const [('Set', '16'), ('Süre', '52 dk')]),
      begeni: 76,
      alinti: 5,
      yanitlar: const [('umut', 'Ertesi gün daha kötü, hazır ol.')]),
  OrnekPaylasim(
      'p4',
      'umut',
      1500,
      Post(
          at: _t,
          tag: 'yemek',
          assets: const ['assets/kamera/tabak.webp'],
          text: 'Antrenman sonrası tabağım. Kamera tek tek saydı #protein',
          stats: const [('Kalori', '540 kcal'), ('Protein', '41 g')]),
      begeni: 22),
  OrnekPaylasim(
      'p5',
      'ece',
      2900,
      Post(
          at: _t,
          tag: 'antrenman',
          text: '30 gün aralıksız. İlk hafta en zoruydu, sonra alışkanlık oldu. #seri',
          stats: const [('Antrenman serisi', '30 gün'), ('Su serisi', '18 gün')]),
      begeni: 104,
      alinti: 9,
      yanitlar: const [('deniz', 'Hedefim bu!'), ('ada', 'Tebrikler, sırada 60 var.')]),
];

/// Örnek yazışmalar: karşıdaki kişi ve mesajlar (ondan mı, yazı).
const ornekSohbetler = <String, List<(bool, String)>>{
  'deniz': [
    (true, 'Yarın sabah 7\'de antrenman var mı?'),
    (false, 'Var. Önce ısınma, sonra şınav ve plank.'),
    (true, 'Tamam, bu sefer ben de 20 tekrara çıkacağım.'),
    (false, 'Dirseklerini gövdene yakın tut, daha kolay geliyor.'),
    (true, 'Not aldım. Bitince skorları paylaşalım.'),
  ],
  'ada': [
    (true, 'Dünkü yulafın tarifi neydi?'),
    (false, 'Yarım bardak yulaf, yoğurt, üstüne meyve.'),
    (true, 'Protein az gelmiyor mu?'),
    (false, 'Yanına bir yumurta ekleyince yetiyor.'),
  ],
  'ece': [
    (true, 'Serin kaç gün oldu?'),
    (false, 'Yeni başladım, haftaya görüşürüz.'),
    (true, 'İlk hafta en zoru. Her gün tek set bile olsa gir.'),
  ],
};

/// Örnek sıralama: ülke, boy, kilo, antrenman serisi, su serisi. Listede kimsenin
/// adı görünmez.
const ornekSiralama = <(String, int, int, int, int)>[
  ('DE', 184, 82, 64, 41),
  ('TR', 176, 71, 58, 60),
  ('BR', 172, 68, 47, 22),
  ('JP', 169, 63, 39, 39),
  ('TR', 181, 88, 30, 18),
  ('FR', 165, 57, 21, 25),
  ('AZ', 178, 75, 14, 9),
  ('US', 188, 94, 9, 12),
  ('IT', 171, 66, 4, 6),
];

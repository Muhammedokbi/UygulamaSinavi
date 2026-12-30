import 'package:arena_core/arena_core.dart';

/// Dükkandaki eşyalar. Yalnızca savaşta kazanılan altınla alınır.
/// Kimlikler telefonda saklanır; değiştirilirse alınmış eşyalar kaybolur.
enum EsyaTuru {
  migfer('Başlıklar'),
  gozluk('Gözlükler'),
  boyun('Boyun'),
  zirh('Zırhlar'),
  el('El ekipmanı'),
  aura('Auralar'),
  renk('Renkler'),
  iksir('İksirler');

  const EsyaTuru(this.baslik);
  final String baslik;
}

class Esya {
  const Esya(this.id, this.tur, this.ad, this.fiyat,
      {this.gorsel, this.ton = 0, this.kuvvet = 0, this.enerji = 0, this.dayaniklilik = 0});

  final String id, ad;
  final EsyaTuru tur;
  final int fiyat, kuvvet, enerji, dayaniklilik;

  /// `assets/oyun/` altındaki katman; renklerde ve iksirlerde yoktur.
  final String? gorsel;

  /// Katmanın ya da renklerde gövdenin renk tonu kaç derece kayar.
  final double ton;

  String get etki => [
        if (kuvvet > 0) 'Kuvvet +$kuvvet',
        if (enerji > 0) 'Enerji +$enerji',
        if (dayaniklilik > 0) 'Dayanıklılık +$dayaniklilik',
        if (tur == EsyaTuru.renk) 'Yalnızca görünüm',
        if (tur == EsyaTuru.iksir) 'tek maçlık',
      ].join(', ');
}

const esyalar = [
  Esya('bant', EsyaTuru.migfer, 'Sporcu bandı', 60, gorsel: 'bant', enerji: 2),
  Esya('buz_migfer', EsyaTuru.migfer, 'Buz miğferi', 120, gorsel: 'ice_helmet', enerji: 4),
  Esya('orman_migfer', EsyaTuru.migfer, 'Orman miğferi', 220,
      gorsel: 'ice_helmet', ton: -120, enerji: 4, dayaniklilik: 2),
  Esya('kor_migfer', EsyaTuru.migfer, 'Kor miğferi', 350,
      gorsel: 'fire_helmet', kuvvet: 4, enerji: 4),
  Esya('tac', EsyaTuru.migfer, 'Şampiyon tacı', 800, gorsel: 'tac', kuvvet: 5, enerji: 5, dayaniklilik: 5),
  Esya('gozluk', EsyaTuru.gozluk, 'Güneş gözlüğü', 90, gorsel: 'gozluk', enerji: 2),
  Esya('kalp_gozluk', EsyaTuru.gozluk, 'Kalpli gözlük', 160, gorsel: 'kalpgozluk', enerji: 3),
  Esya('papyon', EsyaTuru.boyun, 'Papyon', 70, gorsel: 'papyon', enerji: 2),
  Esya('atki', EsyaTuru.boyun, 'Kırmızı atkı', 110, gorsel: 'atki', dayaniklilik: 3),
  Esya('madalya', EsyaTuru.boyun, 'Altın madalya', 300, gorsel: 'madalya', kuvvet: 3, enerji: 3),
  Esya('buz_zirh', EsyaTuru.zirh, 'Buz zırhı', 200, gorsel: 'ice_armor', dayaniklilik: 5),
  Esya('orman_zirh', EsyaTuru.zirh, 'Orman zırhı', 320,
      gorsel: 'ice_armor', ton: -120, dayaniklilik: 6, enerji: 2),
  Esya('kor_zirh', EsyaTuru.zirh, 'Kor zırhı', 500,
      gorsel: 'fire_armor', kuvvet: 4, dayaniklilik: 7),
  Esya('dambil', EsyaTuru.el, 'Dambıl', 100, gorsel: 'dambil', kuvvet: 3),
  Esya('kalkan', EsyaTuru.el, 'Yıldızlı kalkan', 280, gorsel: 'kalkan', dayaniklilik: 6),
  Esya('kilic', EsyaTuru.el, 'Kılıç', 380, gorsel: 'kilic', kuvvet: 7),
  Esya('aura_buz', EsyaTuru.aura, 'Buz aurası', 250, gorsel: 'aura_buz', enerji: 4),
  Esya('aura_simsek', EsyaTuru.aura, 'Şimşek aurası', 450, gorsel: 'aura_simsek', kuvvet: 3, enerji: 4),
  Esya('aura_alev', EsyaTuru.aura, 'Alev aurası', 600, gorsel: 'aura_alev', kuvvet: 6, enerji: 3),
  Esya('renk_zumrut', EsyaTuru.renk, 'Zümrüt', 150, ton: -55),
  Esya('renk_mor', EsyaTuru.renk, 'Mor', 150, ton: 65),
  Esya('renk_pembe', EsyaTuru.renk, 'Pembe', 200, ton: 120),
  Esya('renk_altin', EsyaTuru.renk, 'Altın', 400, ton: -150),
  Esya('iksir', EsyaTuru.iksir, 'Kuvvet iksiri', 40, kuvvet: 10),
  Esya('iksir_enerji', EsyaTuru.iksir, 'Enerji iksiri', 40, enerji: 10),
  Esya('iksir_kalkan', EsyaTuru.iksir, 'Dayanıklılık iksiri', 40, dayaniklilik: 10),
];

Esya? esyaBul(String? id) => esyalar.where((e) => e.id == id).firstOrNull;

/// Ejderhaya takılan eşyaların gücü eklenmiş hali.
PetStats kusan(PetStats pet, Iterable<Esya> takilan) {
  int ekle(int v, int Function(Esya) f) =>
      takilan.fold(v, (t, e) => t + f(e)).clamp(PetStats.minStat, PetStats.maxStat);
  return PetStats(
    strength: ekle(pet.strength, (e) => e.kuvvet),
    energy: ekle(pet.energy, (e) => e.enerji),
    endurance: ekle(pet.endurance, (e) => e.dayaniklilik),
    level: pet.level,
  );
}

/// Rakibin gücünün hesaplandığı değer: eşya gücünün çoğu rakibe de yansır,
/// kalanı oyuncunun üstünlüğüdür. Yoksa tam donanımla her maç kazanılır.
PetStats rakipTabani(PetStats esyasiz, PetStats kusanmis) {
  int ara(int a, int b) => (a + (b - a) * 0.8).round();
  return PetStats(
    strength: ara(esyasiz.strength, kusanmis.strength),
    energy: ara(esyasiz.energy, kusanmis.energy),
    endurance: ara(esyasiz.endurance, kusanmis.endurance),
    level: esyasiz.level,
  );
}

/// Ejderhanın büyüme evresi. Seviye spor ve yemek kayıtlarıyla artar.
class Evre {
  const Evre(this.ad, this.seviye, this.boy);
  final String ad;
  final int seviye;

  /// Tam boya oranı.
  final double boy;
}

const evreler = [
  Evre('Yavru ejderha', 1, 0.7),
  Evre('Genç ejderha', 5, 0.8),
  Evre('Usta ejderha', 10, 0.9),
  Evre('Efsane ejderha', 20, 1),
];

Evre evreOf(int seviye) => evreler.lastWhere((e) => seviye >= e.seviye, orElse: () => evreler.first);

Evre? sonrakiEvre(int seviye) => evreler.where((e) => e.seviye > seviye).firstOrNull;

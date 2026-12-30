/// Kamera bölümünün tanıdığı yiyecekler. Değer tabloları ve model sınıflarının
/// sırası VitaFit projesinden (github.com/Adaptorium/VitaFit) alındı.
library;

import '../data/topluluk.dart' show foldTr;

/// 100 gramdaki (içecekte 100 ml) yaklaşık değerler ve bir porsiyonun gramı.
class Besin {
  final String ad;
  final int porsiyon;
  final double kcal, protein, karb, yag;
  final bool sivi;
  const Besin(this.ad, this.porsiyon, this.kcal, this.protein, this.karb, this.yag, {this.sivi = false});

  static Besin _satir(String s) {
    final p = s.split(';');
    double n(int i) => double.parse(p[i]);
    return Besin(p[0], int.parse(p[1]), n(2), n(3), n(4), n(5));
  }

  Map<String, dynamic> toJson() =>
      {'a': ad, 'g': porsiyon, 'k': kcal, 'p': protein, 'c': karb, 'y': yag, if (sivi) 's': true};
  factory Besin.fromJson(Map<String, dynamic> j) => Besin(
      j['a'] as String, j['g'] as int, (j['k'] as num).toDouble(), (j['p'] as num).toDouble(),
      (j['c'] as num).toDouble(), (j['y'] as num).toDouble(), sivi: j['s'] == true);
}

/// Bir öğünün parçası.
class Parca {
  Besin besin;
  int gram;
  Parca(this.besin, this.gram);
  double get kcal => besin.kcal * gram / 100;
  double get protein => besin.protein * gram / 100;
  double get karb => besin.karb * gram / 100;
  double get yag => besin.yag * gram / 100;
}

/// Öğün kaydının adı: "Pirinç pilavı, Köfte ve 2 çeşit daha".
String ogunAdi(List<Parca> p) {
  final s = [...p]..sort((a, b) => b.kcal.compareTo(a.kcal));
  final ad = s.take(s.length == 3 ? 3 : 2).map((e) => e.besin.ad).join(', ');
  return s.length > 3 ? '$ad ve ${s.length - 2} çeşit daha' : ad;
}

/// Sık yenenler.
final genelBesinler = [for (final s in _genel.split('\n')) Besin._satir(s)];

/// Türk yemekleri modelinin sınıfları, modelin sırasıyla.
final turkYemekleri = [for (final s in _turk.split('\n')) Besin._satir(s)];

/// Tabak modelinin sınıfları (FoodSeg103), modelin sırasıyla. 0 arka plan, 103 tanınmayan.
final tabakSiniflari = [for (final s in _tabak.split('\n')) Besin._satir(s)];

/// Aramada görünen hepsi, aynı ad bir kez.
final tumBesinler = () {
  final ad = <String>{};
  return [
    for (final b in [...genelBesinler, ...turkYemekleri, ...tabakSiniflari.skip(1)])
      if (ad.add(b.ad)) b
  ]..sort((a, b) => foldTr(a.ad).compareTo(foldTr(b.ad)));
}();

/// Tabak modelinin saydığı pikseller (sınıf başına) -> yiyecekler ve gramları.
/// Gram, tabağın kadrajda kapladığı alandan kaba bir tahmindir.
List<Parca> tabaktan(List<int> piksel, {int enCok = 6}) {
  final toplam = piksel.fold(0, (a, b) => a + b);
  final yemek = toplam == 0 ? 0.0 : 1 - (piksel[0] + piksel[103]) / toplam;
  if (yemek < .06) return [];
  final pay = <String, double>{};
  final besin = <String, Besin>{};
  for (var i = 1; i < 103; i++) {
    if (piksel[i] < toplam * .015) continue;
    final b = tabakSiniflari[i];
    // Yapraklar yer kaplar ama hafiftir.
    final agirlik = const {76, 80, 89, 91}.contains(i) ? .22 : const {37, 52, 58, 94}.contains(i) ? .5 : 1.0;
    besin[b.ad] = b;
    pay[b.ad] = (pay[b.ad] ?? 0) + piksel[i] * agirlik;
  }
  final adlar = (pay.keys.toList()..sort((a, b) => pay[b]!.compareTo(pay[a]!))).take(enCok).toList();
  final t = adlar.fold(0.0, (s, a) => s + pay[a]!);
  final gram = (yemek * 700).clamp(80, 700);
  return [for (final a in adlar) Parca(besin[a]!, (gram * pay[a]! / t).round().clamp(1, 700))];
}

/// Buzdolabı fotoğrafında görülen yiyeceklerin adları, çok yer kaplayan önce.
List<String> raftan(List<int> piksel) {
  final toplam = piksel.fold(0, (a, b) => a + b);
  final s = [for (var i = 1; i < 103; i++) if (piksel[i] > toplam * .006) i]
    ..sort((a, b) => piksel[b].compareTo(piksel[a]));
  return {for (final i in s) tabakSiniflari[i].ad}.toList();
}

/// Türk yemekleri modelinin en olası üç cevabı.
List<(Besin, double)> yemekTahmini(List<double> puan) {
  if (puan.length != turkYemekleri.length) return [];
  final s = List.generate(puan.length, (i) => i)..sort((a, b) => puan[b].compareTo(puan[a]));
  return [for (final i in s.take(3)) if (puan[i] >= .05) (turkYemekleri[i], puan[i])];
}

const _genel = '''Haşlanmış yumurta;50;155;13;1.1;11
Beyaz peynir;30;265;14;4;21
Kaşar peyniri;25;350;25;2;27
Lor peyniri;60;100;17;3;2
Siyah zeytin;20;150;1;4;15
Tam buğday ekmeği;30;247;13;41;4
Ekmek;25;265;9;49;3
Simit;100;330;10;58;7
Menemen;200;95;5;4;6.5
Bal;15;304;0.3;82;0
Tereyağı;10;717;1;0;81
Yulaf;40;379;13;68;6.5
Süt;200;61;3.2;4.8;3.3
Yoğurt;150;61;3.5;4.7;3.3
Ayran;200;35;2;3;1.6
Kefir;200;55;3;5;2.5
Mercimek çorbası;250;70;4;10;1.6
Ezogelin çorbası;250;65;3;10;1.5
Tarhana çorbası;250;55;2;8;1.6
Tavuk göğsü (pişmiş);150;165;31;0;3.6
Köfte;120;245;19;6;16
Et döner;120;250;23;3;16
Lahmacun;150;220;10;26;8
Mantı;250;185;8;25;6
Kuru fasulye;200;130;7;18;3
Nohut (haşlanmış);150;164;9;27;2.6
Bulgur pilavı;160;125;3;22;2.8
Pirinç pilavı;150;165;3;28;4.5
Makarna (haşlanmış);180;158;6;31;1
Somon (pişmiş);150;206;22;0;12
Ton balığı (suda);100;116;26;0;1
Cacık;200;45;3;4;2
Çoban salata;180;58;1;5;4
Zeytinyağı;10;884;0;0;100
Domates;120;18;0.9;3.9;0.2
Salatalık;100;15;0.7;3.6;0.1
Biber;50;25;1;5;0.3
Patates (haşlanmış);150;87;2;20;0.1
Avokado;80;160;2;8.5;15
Elma;150;52;0.3;14;0.2
Muz;120;89;1.1;23;0.3
Portakal;160;47;0.9;12;0.1
Çilek;150;32;0.7;7.7;0.3
Karpuz;200;30;0.6;8;0.2
Ceviz;25;654;15;14;65
Badem;25;579;21;22;50
Fındık;25;628;15;17;61
Bitter çikolata;20;550;6;52;35
Baklava;40;430;6;52;22
Türk kahvesi (sade);65;2;0.2;0;0
Çay (şekersiz);150;1;0;0;0''';

const _turk = '''Aşure;180;145;3;28;2.5
Baklava;40;430;6;52;22
Biber dolması;180;130;4;17;5
Börek;120;290;9;31;15
Çiğ köfte;100;180;5;30;4.5
Enginar;160;85;2;10;4
Et sote;180;175;17;4;10
Gözleme;160;250;8;31;10
Hamsi;150;195;24;3;10
Hünkâr beğendi;220;165;12;9;9
İçli köfte;90;230;10;24;10
Ispanak yemeği;180;78;3;7;4
İzmir köfte;220;160;10;12;8
Karnıyarık;200;150;8;7;10
Kebap;160;250;22;2;17
Kısır;150;170;4;26;6
Kuru fasulye;200;130;7;18;3
Lahmacun;150;220;10;26;8
Lokum;20;360;0;90;0
Mantı;250;185;8;25;6
Mücver;90;195;6;18;11
Pirinç pilavı;150;165;3;28;4.5
Simit;100;330;10;58;7
Taze fasulye yemeği;180;78;2;8;4
Yaprak sarma;150;175;3;24;7''';

const _tabak = '''Haşlanmış yumurta;50;155;13;1.1;11
Şekerleme;100;390;0;97;0
Yumurtalı tart;100;270;6;31;14
Patates kızartması;100;312;3;41;15
Bitter çikolata;20;550;6;52;35
Bisküvi;100;460;6;70;17
Patlamış mısır;100;387;13;78;5
Puding;100;125;3;21;3
Dondurma;100;207;4;24;11
Beyaz peynir;30;265;14;4;21
Kek;100;350;5;50;14
Şarap;100;85;0;3;0
Milkshake;100;110;3;18;3
Türk kahvesi (sade);65;2;0.2;0;0
Meyve suyu;100;45;0;11;0
Süt;200;61;3.2;4.8;3.3
Çay (şekersiz);150;1;0;0;0
Badem;25;579;21;22;50
Barbunya;100;127;9;23;1
Kaju;100;553;18;30;44
Kuru turna yemişi;100;325;0;83;1
Soya;100;172;18;8;9
Ceviz;25;654;15;14;65
Yer fıstığı;100;567;26;16;49
Haşlanmış yumurta;50;155;13;1.1;11
Elma;150;52;0.3;14;0.2
Hurma;100;282;2;75;0
Kayısı;100;48;1;11;0
Avokado;80;160;2;8.5;15
Muz;120;89;1.1;23;0.3
Çilek;150;32;0.7;7.7;0.3
Kiraz;100;63;1;16;0
Yaban mersini;100;57;1;14;0
Ahududu;100;52;1;12;1
Mango;100;60;1;15;0
Siyah zeytin;20;150;1;4;15
Şeftali;100;39;1;10;0
Limon;100;29;1;9;0
Armut;100;57;0;15;0
İncir;100;74;1;19;0
Ananas;100;50;1;13;0
Üzüm;100;69;1;18;0
Kivi;100;61;1;15;1
Kavun;100;34;1;8;0
Portakal;160;47;0.9;12;0.1
Karpuz;200;30;0.6;8;0.2
Biftek;100;250;26;0;16
Domuz eti;100;242;27;0;14
Tavuk göğsü (pişmiş);150;165;31;0;3.6
Sosis;100;300;12;2;27
Kavurma;100;300;25;0;22
Kuzu eti;100;294;25;0;21
Sos;100;130;2;8;10
Yengeç;100;97;19;0;2
Somon (pişmiş);150;206;22;0;12
Midye;100;172;24;7;4
Karides;100;99;24;0;0
Mercimek çorbası;250;70;4;10;1.6
Ekmek;25;265;9;49;3
Mısır;100;96;3;21;2
Hamburger;100;250;13;28;10
Pizza;100;266;11;33;10
Buharda çörek;100;230;7;45;2
Mantı;250;185;8;25;6
Makarna (haşlanmış);180;158;6;31;1
Erişte;100;150;5;28;2
Pirinç pilavı;150;165;3;28;4.5
Turta;100;260;3;36;12
Tofu;100;76;8;2;5
Patlıcan;100;25;1;6;0
Patates (haşlanmış);150;87;2;20;0.1
Sarımsak;100;149;6;33;1
Karnabahar;100;25;2;5;0
Domates;120;18;0.9;3.9;0.2
Deniz yosunu;100;43;2;10;1
Kurutulmuş yosun;100;300;30;45;4
Taze soğan;100;32;2;7;0
Yapraklı sebze;100;20;2;3;0
Zencefil;100;80;2;18;1
Bamya;100;33;2;7;0
Marul;100;15;1;3;0
Balkabağı;100;26;1;7;0
Salatalık;100;15;0.7;3.6;0.1
Turp;100;16;1;3;0
Havuç;100;41;1;10;0
Kuşkonmaz;100;20;2;4;0
Bambu filizi;100;27;3;5;0
Brokoli;100;34;3;7;0
Kereviz sapı;100;16;1;3;0
Taze yeşillik;100;35;3;6;1
Bezelye;100;81;5;14;0
Lahana;100;25;1;6;0
Fasulye filizi;100;30;3;6;0
Soğan;100;40;1;9;0
Biber;50;25;1;5;0.3
Taze fasulye;100;31;2;7;0
Taze fasulye;100;31;2;7;0
İstiridye mantarı;100;33;3;6;0
Şitake mantarı;100;34;2;7;0
Enoki mantarı;100;37;3;8;0
İstiridye mantarı;100;33;3;6;0
Kültür mantarı;100;22;3;3;0
Çoban salata;180;58;1;5;4''';

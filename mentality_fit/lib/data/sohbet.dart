/// Koçla sohbetin bir mesajı.
class KocMesaji {
  final String metin;
  final bool benden;

  /// Bilge'nin yazdığı cevap; false ise kayıtlardan hazır cevap.
  final bool bilge;

  /// "Bence bunu yap" düğmeleriyle açılan hareketler.
  final List<String> hareketler;
  const KocMesaji(this.metin,
      {required this.benden, this.bilge = false, this.hareketler = const []});

  Map<String, dynamic> toJson() => {'m': metin, 'b': benden, if (bilge) 'y': true, if (hareketler.isNotEmpty) 'h': hareketler};
  factory KocMesaji.fromJson(Map<String, dynamic> j) =>
      KocMesaji(j['m'] as String, benden: j['b'] as bool, bilge: j['y'] == true,
          hareketler: (j['h'] as List? ?? const []).cast<String>());
}

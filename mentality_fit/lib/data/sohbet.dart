/// Koçla sohbetin bir mesajı.
class KocMesaji {
  final String metin;
  final bool benden;

  /// Bilge'nin yazdığı cevap; false ise kayıtlardan hazır cevap.
  final bool bilge;
  const KocMesaji(this.metin, {required this.benden, this.bilge = false});

  Map<String, dynamic> toJson() => {'m': metin, 'b': benden, if (bilge) 'y': true};
  factory KocMesaji.fromJson(Map<String, dynamic> j) =>
      KocMesaji(j['m'] as String, benden: j['b'] as bool, bilge: j['y'] == true);
}

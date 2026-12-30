import 'package:flutter/widgets.dart';

/// Tarif Kutusu'nun spor tarafından bildiği her şey. Bu klasör spor kodunu
/// içe aktarmaz; bağlantı lib/kopru içinde kurulur. Bağlantı yoksa (null)
/// Tarif Kutusu tek başına çalışır.
abstract class SporBaglantisi implements Listenable {
  /// Spor profilindeki ad; girilmediyse null.
  String? get name;

  int get kcalToday;
  int get proteinToday;

  /// Günlük hedefler; bilgi formu doldurulmadıysa 0.
  int get kcalGoal;
  int get proteinGoal;

  bool get wantsFatLoss;
  bool get wantsGain;

  /// Yenen bir porsiyonu spor günlüğüne ekler.
  Future<void> ate(String name, int kcal, int protein);

  /// Kamera bölümünün buzdolabı taramasını açar.
  Future<void> scanFridge(BuildContext context);

  /// Beğenilen tarifi uygulamanın Medya bölümünde paylaşmaya açar.
  /// [photo] tarif fotoğrafının dosya yolu, [credit] kartta yazacak atıfı.
  Future<void> share(BuildContext context,
      {required String name,
      required List<(String, String)> facts,
      required String photo,
      required String credit});
}

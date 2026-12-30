import 'package:flutter/foundation.dart';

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
}

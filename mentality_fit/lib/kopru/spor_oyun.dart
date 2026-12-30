import 'dart:math' as math;

import 'package:arena_core/arena_core.dart';

import '../data/store.dart';

/// Ejderhanın gücü spor kayıtlarından gelir. Oyunun başlangıç değeri 10'dur.
///  - Kuvvet: girilen her iki set 1 puan.
///  - Enerji: su hedefi tutturulan her gün 3, güne eklenen her yemek 1 puan.
///  - Dayanıklılık: antrenman yapılan her gün 5 puan.
/// Hepsi toplam kayıttan hesaplanır; seri bozulunca ejderha zayıflamaz.
PetStats petOf(AppStore s) {
  int stat(int v) => math.min(PetStats.maxStat, 10 + v);
  return PetStats(
    strength: stat(s.sets.length ~/ 2),
    energy: stat(s.waterDays * 3 + s.meals.length),
    endurance: stat(s.workoutDays * 5),
    level: s.level,
  );
}

import 'dart:math' as math;

import 'package:arena_core/arena_core.dart';

import '../data/store.dart';

/// Ejderhanın gücü spor kayıtlarından gelir. Oyunun başlangıç değeri 10'dur.
///  - Kuvvet: girilen her iki set 1 puan.
///  - Enerji: su serisinin her günü 3, güne eklenen her yemek 1 puan.
///  - Dayanıklılık: antrenman serisinin her günü 3, bu haftaki her antrenman günü 2 puan.
PetStats petOf(AppStore s) {
  int stat(int v) => math.min(PetStats.maxStat, 10 + v);
  return PetStats(
    strength: stat(s.sets.length ~/ 2),
    energy: stat(s.waterStreak * 3 + s.meals.length),
    endurance: stat(s.streak * 3 + s.weekWorkouts * 2),
    level: s.level,
  );
}

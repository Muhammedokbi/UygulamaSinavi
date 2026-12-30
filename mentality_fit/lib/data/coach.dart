// Kişisel koç: boy, kilo, yaş ve hedefe göre "Bugün bunları yap" önerisi.
// Uygulama [AiCoach] arayüzüne bağlı. Şimdilik kural tabanlı [RuleBasedCoach]
// çalışıyor; gerçek yapay zeka modeli (API anahtarıyla) bağlanınca
// sadece yeni bir AiCoach sınıfı yazılıp [aiCoach] değiştirilecek.

import 'dart:math' as math;

import '../koc/haftalik.dart';

class BodyProfile {
  final String name;
  final int heightCm;
  final double weightKg;
  final int age;
  final String sex; // 'Kadın', 'Erkek' veya 'Belirtmek istemiyorum'
  final String goal;
  final bool trainsAtHome;
  const BodyProfile({
    required this.name,
    required this.heightCm,
    required this.weightKg,
    required this.age,
    required this.sex,
    required this.goal,
    required this.trainsAtHome,
  });

  double get bmi => weightKg / math.pow(heightCm / 100, 2);

  String get bmiLabel {
    final b = bmi;
    if (b < 18.5) return 'Zayıf';
    if (b < 25) return 'Normal';
    if (b < 30) return 'Fazla kilolu';
    return 'Obez';
  }

  /// Mifflin-St Jeor bazal metabolizma; cinsiyet belirtilmemişse ortalaması.
  double get bmr {
    final base = 10 * weightKg + 6.25 * heightCm - 5 * age;
    return switch (sex) {
      'Erkek' => base + 5,
      'Kadın' => base - 161,
      _ => base - 78,
    };
  }

  BodyProfile withWeight(double kg) => BodyProfile(
      name: name,
      heightCm: heightCm,
      weightKg: kg,
      age: age,
      sex: sex,
      goal: goal,
      trainsAtHome: trainsAtHome);

  bool get wantsFatLoss => goal == 'Yağ yakmak' || bmi >= 27;
  bool get wantsGain => !wantsFatLoss && (goal == 'Kas kazanmak' || bmi < 18.5);

  Map<String, dynamic> toJson() => {
        'name': name,
        'h': heightCm,
        'w': weightKg,
        'age': age,
        'sex': sex,
        'goal': goal,
        'home': trainsAtHome,
      };

  factory BodyProfile.fromJson(Map<String, dynamic> j) => BodyProfile(
        name: j['name'] as String,
        heightCm: j['h'] as int,
        weightKg: (j['w'] as num).toDouble(),
        age: j['age'] as int,
        sex: j['sex'] as String,
        goal: j['goal'] as String,
        trainsAtHome: j['home'] as bool,
      );
}

/// Günlük hedefler: spor, yemek ve su bölümleri aynı değerleri kullanır.
class DailyTargets {
  final int calories;
  final int proteinGrams;
  final double waterLiters;
  final int steps;
  const DailyTargets(this.calories, this.proteinGrams, this.waterLiters, this.steps);

  factory DailyTargets.of(BodyProfile p) {
    // Günlük enerji: hafif aktif kabul (x1.45), hedefe göre ayar
    final tdee = p.bmr * 1.45;
    final loss = p.wantsFatLoss, gain = p.wantsGain;
    return DailyTargets(
      (loss ? tdee - 400 : gain ? tdee + 250 : tdee).round(),
      (p.weightKg * (loss || gain ? 1.8 : 1.4)).round(),
      ((p.weightKg * 0.035) * 10).round() / 10,
      p.bmi >= 30 ? 7000 : (loss ? 10000 : 8000),
    );
  }
}

class PlanItem {
  final String exerciseId;
  final String prescription; // "3 set × 12 tekrar"
  const PlanItem(this.exerciseId, this.prescription);
}

class CoachPlan {
  final String headline;
  final String reason;
  final List<PlanItem> workout;
  final int calories;
  final int proteinGrams;
  final double waterLiters;
  final int steps;
  final List<String> tips;
  const CoachPlan({
    required this.headline,
    required this.reason,
    required this.workout,
    required this.calories,
    required this.proteinGrams,
    required this.waterLiters,
    required this.steps,
    required this.tips,
  });
}

abstract class AiCoach {
  /// [gun]: haftalık listenin bugünü (bkz. koc/haftalik.dart).
  Future<CoachPlan> todayPlan(BodyProfile p, PlanGunu gun);
}

class RuleBasedCoach implements AiCoach {
  @override
  Future<CoachPlan> todayPlan(BodyProfile p, PlanGunu gun) async {
    final bmi = p.bmi;

    final fatLoss = p.wantsFatLoss, gain = p.wantsGain;
    final targets = DailyTargets.of(p);

    final first = p.name.split(' ').first;
    final reason = switch (p.bmiLabel) {
      'Zayıf' =>
        'Vücut kitle indeksin ${bmi.toStringAsFixed(1)}. Kilo almak için kaloriyi biraz artırıp ağırlık çalışmasına odaklanıyoruz.',
      'Normal' =>
        'Vücut kitle indeksin ${bmi.toStringAsFixed(1)}, sağlıklı aralıkta. Hedefin olan "${p.goal.toLowerCase()}" için dengeli bir gün planladım.',
      'Fazla kilolu' =>
        'Vücut kitle indeksin ${bmi.toStringAsFixed(1)}. Hafif kalori açığı ve bol hareketle yağ yakmayı destekliyoruz.',
      _ =>
        'Vücut kitle indeksin ${bmi.toStringAsFixed(1)}. Eklemlerini yormayan, kontrollü hareketlerle başlıyoruz.',
    };

    final tips = <String>[
      if (gun.odak == null)
        'Bugün kasların dinleniyor. Hafif bir yürüyüş ya da esneme yeter.'
      else
        'Antrenmandan önce 5 dakika ısın, sonra 5 dakika esne.',
      if (fatLoss) 'Akşam yemeğinde tabağının yarısını sebzeyle doldur.',
      if (gain) 'Her öğünde bir avuç protein kaynağı (yumurta, tavuk, yoğurt) olsun.',
      if (p.age >= 50) 'Hareketleri yavaş ve kontrollü yap, ağrı olursa dur.',
    ];

    return CoachPlan(
      headline: gun.odak == null
          ? '$first, bugün dinlenme günü'
          : '$first, bugün ${gun.odak!.toLowerCase()} günü',
      reason: reason,
      workout: [for (final h in gun.hareketler) PlanItem(h.hareket.id, h.recete)],
      calories: targets.calories,
      proteinGrams: targets.proteinGrams,
      waterLiters: targets.waterLiters,
      steps: targets.steps,
      tips: tips,
    );
  }
}

AiCoach aiCoach = RuleBasedCoach();

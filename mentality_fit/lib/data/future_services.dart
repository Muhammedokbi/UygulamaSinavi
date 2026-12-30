// Gelecekte gelecek özelliklerin altyapısı.
// Arayüzler hazır; şimdilik örnek (demo) uygulamalar kullanılıyor.
// Gerçek yapay zeka / görüntü analizi servisi bağlanınca sadece
// bu sınıfların gerçek sürümleri yazılacak.

// ---------------- AI antrenman programı ----------------

class ProgramRequest {
  final String goal; // ör. Kas kazanmak
  final String level; // Başlangıç / Orta / İleri
  final int daysPerWeek;
  const ProgramRequest({required this.goal, required this.level, required this.daysPerWeek});
}

class ProgramDay {
  final String title;
  final List<String> exercises; // "Squat 4x8" gibi
  const ProgramDay(this.title, this.exercises);
}

abstract class WorkoutProgramGenerator {
  Future<List<ProgramDay>> generate(ProgramRequest request);
}

class DemoProgramGenerator implements WorkoutProgramGenerator {
  @override
  Future<List<ProgramDay>> generate(ProgramRequest r) async {
    await Future<void>.delayed(const Duration(milliseconds: 600));
    final reps = r.goal == 'Yağ yakmak' ? '3x15' : (r.goal == 'Güç' ? '5x5' : '4x8');
    const split = [
      ProgramDay('İtiş', ['Bench Press', 'Omuz Press', 'Şınav']),
      ProgramDay('Çekiş', ['Deadlift', 'Barbell Row', 'Barfiks']),
      ProgramDay('Bacak', ['Squat', 'Lunge', 'Calf Raise']),
    ];
    return List.generate(r.daysPerWeek, (i) {
      final d = split[i % split.length];
      return ProgramDay('Gün ${i + 1} · ${d.title}', d.exercises.map((e) => '$e $reps').toList());
    });
  }
}

// ---------------- Kamera ile yemek analizi ----------------

enum FoodVerdict { eat, moderate, avoid }

class FoodAnalysis {
  final String foodName;
  final int healthScore; // 0 (zararlı) - 100 (faydalı)
  final FoodVerdict verdict;
  final List<String> benefits;
  final List<String> risks;
  const FoodAnalysis({
    required this.foodName,
    required this.healthScore,
    required this.verdict,
    required this.benefits,
    required this.risks,
  });

  String get verdictText => switch (verdict) {
        FoodVerdict.eat => 'Yiyebilirsin',
        FoodVerdict.moderate => 'Az miktarda ye',
        FoodVerdict.avoid => 'Yememeni öneririz',
      };
}

abstract class FoodAnalyzer {
  /// [imageBytes]: kameradan alınan fotoğraf.
  Future<FoodAnalysis> analyze(List<int> imageBytes, {required String userGoal});
}

class DemoFoodAnalyzer implements FoodAnalyzer {
  @override
  Future<FoodAnalysis> analyze(List<int> imageBytes, {required String userGoal}) async {
    await Future<void>.delayed(const Duration(milliseconds: 800));
    return const FoodAnalysis(
      foodName: 'Izgara tavuk salata',
      healthScore: 86,
      verdict: FoodVerdict.eat,
      benefits: ['Yüksek protein', 'Lif açısından zengin', 'Düşük şeker'],
      risks: ['Sos fazla ise kalori artar'],
    );
  }
}

// Gelecekte gelecek özelliklerin altyapısı.
// Arayüzler hazır; şimdilik örnek (demo) uygulamalar kullanılıyor.
// Gerçek yapay zeka / görüntü analizi servisi bağlanınca sadece
// bu sınıfların gerçek sürümleri yazılacak.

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

/// Virtual pet progression stats. Values are produced on the server from
/// fitness activity and are always clamped to a safe range.
class PetStats {
  static const int minStat = 0;
  static const int maxStat = 200;

  const PetStats({
    required this.strength,
    required this.energy,
    required this.endurance,
    this.level = 1,
  });

  factory PetStats.fromJson(Map<String, dynamic> json) {
    int stat(String key) {
      final value = json[key];
      if (value is! num) return 0;
      return _clampInt(value.toInt(), minStat, maxStat);
    }

    final levelRaw = json['level'];
    final level = levelRaw is num ? levelRaw.toInt() : 1;
    return PetStats(
      strength: stat('strength'),
      energy: stat('energy'),
      endurance: stat('endurance'),
      level: _clampInt(level, 1, 999),
    );
  }

  final int strength;
  final int energy;
  final int endurance;
  final int level;

  Map<String, dynamic> toJson() => {
        'strength': strength,
        'energy': energy,
        'endurance': endurance,
        'level': level,
      };

  int get maxHealth => 100 + endurance * 5;
  int get maxEnergy => 100 + energy * 2;
  double get energyRegenPerSecond => 12 + energy * 0.1;

  /// Fraction of incoming damage removed. Capped so fights stay readable.
  double get damageReduction {
    final raw = endurance * 0.004;
    return raw < 0.0 ? 0.0 : (raw > 0.5 ? 0.5 : raw);
  }
}

int _clampInt(int value, int min, int max) =>
    value < min ? min : (value > max ? max : value);

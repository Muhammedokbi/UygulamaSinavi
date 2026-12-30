import 'dart:math' as math;

class MatchRewards {
  const MatchRewards({
    required this.outcome,
    required this.coins,
    required this.xp,
  });

  factory MatchRewards.fromJson(Map<String, dynamic> json) => MatchRewards(
        outcome: json['outcome'] as String,
        coins: (json['coins'] as num).toInt(),
        xp: (json['xp'] as num).toInt(),
      );

  /// One of 'win', 'loss' or 'draw'.
  final String outcome;
  final int coins;
  final int xp;

  Map<String, dynamic> toJson() => {'outcome': outcome, 'coins': coins, 'xp': xp};
}

/// Server-only reward formula. Clients never compute rewards themselves.
class RewardCalculator {
  static const int maxCoinsPerMatch = 200;
  static const int maxXpPerMatch = 80;

  static MatchRewards forOutcome({
    required bool won,
    required bool draw,
    required int level,
  }) {
    final safeLevel = math.min(math.max(level, 1), 999);
    if (draw) {
      return const MatchRewards(outcome: 'draw', coins: 20, xp: 15);
    }
    if (won) {
      return MatchRewards(
        outcome: 'win',
        coins: math.min(maxCoinsPerMatch, 60 + safeLevel * 4),
        xp: math.min(maxXpPerMatch, 30 + safeLevel),
      );
    }
    return const MatchRewards(outcome: 'loss', coins: 15, xp: 10);
  }
}

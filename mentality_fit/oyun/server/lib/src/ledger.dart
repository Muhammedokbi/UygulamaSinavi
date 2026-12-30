import 'package:arena_core/arena_core.dart';

/// Persists match rewards. Implementations MUST be idempotent per
/// (playerId, battleId) so a retried settlement never pays twice.
abstract class RewardLedger {
  Future<void> grant(String playerId, String battleId, MatchRewards rewards);
}

/// In-memory ledger for local development and tests.
class InMemoryRewardLedger implements RewardLedger {
  final Set<String> _granted = {};
  final Map<String, int> balances = {};

  @override
  Future<void> grant(String playerId, String battleId, MatchRewards rewards) async {
    if (!_granted.add('$playerId:$battleId')) return;
    balances.update(
      playerId,
      (value) => value + rewards.coins,
      ifAbsent: () => rewards.coins,
    );
  }
}

// TODO(production): FirestoreRewardLedger. Inside one Firestore transaction,
// create players/{uid}/battles/{battleId} (fails if it already exists, which
// makes the grant idempotent) and increment players/{uid}.coins and .xp.

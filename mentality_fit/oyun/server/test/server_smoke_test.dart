import 'package:arena_core/arena_core.dart';
import 'package:arena_server/arena_server.dart';
import 'package:test/test.dart';

void main() {
  test('dev verifier accepts only dev: tokens', () async {
    const verifier = DevTokenVerifier();
    expect(await verifier.verify('dev:player1'), 'player1');
    expect(await verifier.verify('forged-token'), isNull);
    expect(await verifier.verify('dev:'), isNull);
  });

  test('ledger grants are idempotent per battle', () async {
    final ledger = InMemoryRewardLedger();
    final rewards = RewardCalculator.forOutcome(won: true, draw: false, level: 3);
    await ledger.grant('p1', 'b1', rewards);
    await ledger.grant('p1', 'b1', rewards);
    expect(ledger.balances['p1'], rewards.coins);
  });
}

import 'package:flutter_test/flutter_test.dart';
import 'package:mentality_fit/data/store.dart';

void main() {
  test('streak counts consecutive days ending today', () {
    final s = AppStore();
    final now = DateTime.now();
    s.sets.addAll([
      WorkoutSet('squat', 60, 8, now),
      WorkoutSet('squat', 60, 8, now.subtract(const Duration(days: 1))),
      WorkoutSet('squat', 60, 8, now.subtract(const Duration(days: 3))),
    ]);
    expect(s.streak, 2);
    expect(s.xp, 30);
  });
}

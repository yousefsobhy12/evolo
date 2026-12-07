import 'package:evolo/core/entitlements/all_unlocked.dart';
import 'package:evolo/core/entitlements/entitlements.dart';
import 'package:flutter_test/flutter_test.dart';

class _Limited implements Entitlements {
  const _Limited(this.maxHabits);

  @override
  final int? maxHabits;
}

void main() {
  group('AllUnlocked', () {
    test('has no habit limit', () {
      expect(const AllUnlocked().maxHabits, isNull);
    });

    test('lets any number of habits grow', () {
      for (final count in [0, 1, 5, 100, 100000]) {
        expect(
          const AllUnlocked().canAddHabit(count),
          isTrue,
          reason: '$count',
        );
      }
    });
  });

  group('canAddHabit with a limit of 3', () {
    const plan = _Limited(3);

    test('fits while there is room', () {
      expect(plan.canAddHabit(0), isTrue);
      expect(plan.canAddHabit(2), isTrue);
    });

    test('does not fit at the limit or above it', () {
      expect(plan.canAddHabit(3), isFalse);
      expect(plan.canAddHabit(4), isFalse);
    });
  });

  test('a limit of 0 allows nothing', () {
    expect(const _Limited(0).canAddHabit(0), isFalse);
  });
}

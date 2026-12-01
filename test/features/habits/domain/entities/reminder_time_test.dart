import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ReminderTime', () {
    test('accepts the first and the last minute of the day', () {
      expect(ReminderTime(0, 0).minutesAfterMidnight, 0);
      expect(
        ReminderTime(23, 59).minutesAfterMidnight,
        ReminderTime.maxMinutesAfterMidnight,
      );
    });

    test('rejects an hour or a minute that does not exist', () {
      expect(() => ReminderTime(-1, 0), throwsArgumentError);
      expect(() => ReminderTime(24, 0), throwsArgumentError);
      expect(() => ReminderTime(9, -1), throwsArgumentError);
      expect(() => ReminderTime(9, 60), throwsArgumentError);
    });

    test('rejects minutes outside the day', () {
      expect(
        () => ReminderTime.fromMinutesAfterMidnight(-1),
        throwsArgumentError,
      );
      expect(
        () => ReminderTime.fromMinutesAfterMidnight(24 * 60),
        throwsArgumentError,
      );
    });

    test('every minute of the day survives the round trip', () {
      for (var m = 0; m <= ReminderTime.maxMinutesAfterMidnight; m++) {
        expect(
          ReminderTime.fromMinutesAfterMidnight(m).minutesAfterMidnight,
          m,
        );
      }
    });

    test('is equal by hour and minute', () {
      expect(ReminderTime(9, 30), ReminderTime(9, 30));
      expect(ReminderTime(9, 30), isNot(ReminderTime(9, 31)));
      expect(ReminderTime(9, 30), isNot(ReminderTime(10, 30)));
    });

    test('toString is HH:mm', () {
      expect(ReminderTime(7, 5).toString(), '07:05');
    });
  });
}

import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/reminders/data/notification_ids.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  final day = CalendarDay(2027, 1, 15);

  test('the same habit and day always give the same id', () {
    expect(
      NotificationIds.forReminder('h1', day),
      NotificationIds.forReminder('h1', CalendarDay(2027, 1, 15)),
    );
  });

  test('a full plan has no repeated or reserved ids', () {
    // 20 habits x 14 days, more than a plan can hold.
    final ids = [
      for (var habit = 0; habit < 20; habit++)
        for (var offset = 0; offset < 14; offset++)
          NotificationIds.forReminder('habit-$habit', day.addDays(offset)),
    ];

    expect(ids.toSet(), hasLength(ids.length));
    expect(ids, isNot(contains(NotificationIds.refresh)));
    expect(ids, isNot(contains(NotificationIds.test)));
    expect(ids, everyElement(inInclusiveRange(100, 0x7fffffff)));
  });
}

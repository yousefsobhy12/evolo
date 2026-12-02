import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/reminders/data/local_notifications_scheduler.dart';
import 'package:evolo/features/reminders/domain/entities/planned_reminder.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:evolo/features/reminders/domain/usecases/plan_reminders.dart';

/// TEMPORARY, debug builds only: exercises the notification layer on a device
/// before the app schedules anything by itself.
///
/// Each action returns the line the dev menu shows. The notification texts are
/// hard-coded Arabic on purpose, to check how Arabic looks in the tray.
class DebugNotifications {
  const new(this._scheduler);

  final LocalNotificationsScheduler _scheduler;

  static const _texts = ReminderTexts(
    channelName: 'تذكير العادات',
    channelDescription: 'تذكيرات العادات اليومية',
    reminderBody: 'حان وقت عادتك',
    refreshTitle: 'افتح Evolo',
    refreshBody: 'عشان تذكيراتك تستمر',
  );

  static const _habitName = 'قراءة 10 صفحات';

  Future<String> showNow() => _withPermission(() async {
    final result = await _scheduler.showNow(title: _habitName, texts: _texts);
    return await result.fold(_describe, (_) => 'Shown');
  });

  /// Fires at the start of the minute two minutes from now.
  Future<String> scheduleSoon() => _withPermission(() async {
    final target = DateTime.now().add(const Duration(minutes: 2));
    final time = ReminderTime(target.hour, target.minute);
    final result = await _scheduler.replaceAll(
      ReminderPlan(
        reminders: [
          PlannedReminder(
            habitId: 'debug',
            habitName: _habitName,
            moment: ReminderMoment(
              day: CalendarDay.fromDateTime(target),
              time: time,
            ),
          ),
        ],
      ),
      _texts,
    );
    return await result.fold(
      _describe,
      (report) => 'At $time: ${_summary(report)}',
    );
  });

  /// Times the biggest plan the app can produce, twice: from nothing pending
  /// (the worst case, also what a language change costs), then the same plan
  /// again (what a sync costs when nothing changed). Nothing fires today.
  Future<String> timeFullPlan() => _withPermission(() async {
    final tomorrow = CalendarDay.fromDateTime(DateTime.now()).addDays(1);
    const perDay = 20;
    final plan = ReminderPlan(
      reminders: [
        for (var i = 0; i < PlanReminders.maxReminders; i++)
          PlannedReminder(
            habitId: 'stress-${i % perDay}',
            habitName: 'Stress ${i % perDay}',
            moment: ReminderMoment(
              day: tomorrow.addDays(i ~/ perDay),
              time: ReminderTime(9, 0),
            ),
          ),
      ],
    );
    // Start from nothing pending, or the first run would only compare.
    final cleared = await _scheduler.replaceAll(
      ReminderPlan(reminders: const []),
      _texts,
    );
    if (cleared.isLeft()) return await cleared.fold(_describe, (_) => '');

    final watch = Stopwatch()..start();
    final first = await _scheduler.replaceAll(plan, _texts);
    final firstMs = watch.elapsedMilliseconds;
    if (first.isLeft()) return await first.fold(_describe, (_) => '');

    watch
      ..reset()
      ..start();
    final again = await _scheduler.replaceAll(plan, _texts);
    final againMs = watch.elapsedMilliseconds;
    return await again.fold(
      _describe,
      (report) =>
          'From nothing: $firstMs ms. Same plan again: $againMs ms. '
          '${_summary(report)}',
    );
  });

  Future<String> pendingCount() async {
    final result = await _scheduler.pendingCount();
    return await result.fold(_describe, (count) => 'Pending: $count');
  }

  Future<String> cancelPending() async {
    final result = await _scheduler.replaceAll(
      ReminderPlan(reminders: const []),
      _texts,
    );
    return await result.fold(
      _describe,
      (_) => 'Pending notifications cancelled',
    );
  }

  Future<String> _withPermission(Future<String> Function() action) async {
    final permission = await _scheduler.requestNotificationPermission();
    return await permission.fold(
      (failure) async => _describe(failure),
      (granted) async =>
          granted ? await action() : 'Notification permission denied',
    );
  }

  static String _summary(ScheduleReport report) =>
      '${report.scheduledCount} scheduled, '
      '${report.isExact ? 'exact' : 'INEXACT'}';

  static String _describe(Failure failure) => switch (failure) {
    UnknownTimeZoneFailure(:final zoneName) => 'Unknown time zone: $zoneName',
    _ => 'Failed: ${failure.runtimeType} ${failure.cause ?? ''}',
  };
}

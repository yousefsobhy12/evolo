import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/reminders/data/local_notifications_scheduler.dart';
import 'package:evolo/features/reminders/data/notification_ids.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/planned_reminder.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:flutter/services.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

class _MockPlugin extends Mock implements FlutterLocalNotificationsPlugin;

class _MockAndroid extends Mock
    implements AndroidFlutterLocalNotificationsPlugin;

/// What one `zonedSchedule` call received.
typedef _Call = ({
  int id,
  String? title,
  String? body,
  tz.TZDateTime date,
  AndroidScheduleMode mode,
});

void main() {
  setUpAll(() {
    tz_data.initializeTimeZones();
    registerFallbackValue(const InitializationSettings());
    registerFallbackValue(const NotificationDetails());
    registerFallbackValue(AndroidScheduleMode.exact);
    registerFallbackValue(tz.TZDateTime.utc(2027));
    registerFallbackValue(const AndroidNotificationChannel('id', 'name'));
  });

  const texts = ReminderTexts(
    channelName: 'تذكير العادات',
    channelDescription: 'وصف القناة',
    reminderBody: 'حان وقت عادتك',
    refreshTitle: 'افتح Evolo',
    refreshBody: 'عشان تذكيراتك تستمر',
  );

  final today = CalendarDay(2027, 1, 15);
  final nine = ReminderTime(9, 0);
  // 08:00 in Cairo (UTC+2 in January).
  final now = DateTime.utc(2027, 1, 15, 6);

  late _MockPlugin plugin;
  late _MockAndroid android;
  late List<_Call> calls;
  var zoneName = 'Africa/Cairo';

  LocalNotificationsScheduler scheduler({
    Future<String> Function()? deviceZoneName,
  }) => LocalNotificationsScheduler(
    plugin: plugin,
    accentColor: const Color(0xFFFF7617),
    deviceZoneName: deviceZoneName ?? () async => zoneName,
    now: () => now,
  );

  ReminderMoment moment(int offset, [ReminderTime? time]) =>
      ReminderMoment(day: today.addDays(offset), time: time ?? nine);

  PlannedReminder reminder(int offset, {ReminderTime? time}) => PlannedReminder(
    habitId: 'h1',
    habitName: 'قراءة',
    moment: moment(offset, time),
  );

  setUp(() {
    zoneName = 'Africa/Cairo';
    plugin = _MockPlugin();
    android = _MockAndroid();
    calls = [];

    when(
      () => plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >(),
    ).thenReturn(android);
    when(() => plugin.initialize(settings: any(named: 'settings')))
        .thenAnswer((_) async => true);
    when(plugin.cancelAllPendingNotifications).thenAnswer((_) async {});
    when(() => android.createNotificationChannel(any()))
        .thenAnswer((_) async {});
    when(android.canScheduleExactNotifications).thenAnswer((_) async => true);
    when(
      () => plugin.zonedSchedule(
        id: any(named: 'id'),
        title: any(named: 'title'),
        body: any(named: 'body'),
        scheduledDate: any(named: 'scheduledDate'),
        notificationDetails: any(named: 'notificationDetails'),
        androidScheduleMode: any(named: 'androidScheduleMode'),
      ),
    ).thenAnswer((invocation) async {
      final args = invocation.namedArguments;
      calls.add((
        id: args[#id] as int,
        title: args[#title] as String?,
        body: args[#body] as String?,
        date: args[#scheduledDate] as tz.TZDateTime,
        mode: args[#androidScheduleMode] as AndroidScheduleMode,
      ));
    });
  });

  group('instantOf (Africa/Cairo)', () {
    late tz.Location cairo;
    setUp(() => cairo = tz.getLocation('Africa/Cairo'));

    DateTime utcOf(CalendarDay day, ReminderTime time) {
      final instant = LocalNotificationsScheduler.instantOf(
        ReminderMoment(day: day, time: time),
        cairo,
      );
      return DateTime.fromMillisecondsSinceEpoch(
        instant.millisecondsSinceEpoch,
        isUtc: true,
      );
    }

    test('9:00 in winter is 07:00 UTC', () {
      expect(utcOf(today, nine), DateTime.utc(2027, 1, 15, 7));
    });

    test('9:00 in summer time is 06:00 UTC', () {
      expect(
        utcOf(CalendarDay(2027, 7, 15), nine),
        DateTime.utc(2027, 7, 15, 6),
      );
    });

    test('a time skipped by the spring change moves after the gap', () {
      // Clocks jump from 00:00 to 01:00 on Friday 2027-04-30.
      final instant = LocalNotificationsScheduler.instantOf(
        ReminderMoment(
          day: CalendarDay(2027, 4, 30),
          time: ReminderTime(0, 30),
        ),
        cairo,
      );

      expect((instant.day, instant.hour, instant.minute), (30, 1, 30));
    });
  });

  group('replaceAll', () {
    test('schedules each reminder in the device zone', () async {
      final result = await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0), reminder(1)]),
        texts,
      );

      expect(
        result,
        const Right<Failure, ScheduleReport>(
          ScheduleReport(scheduledCount: 2, isExact: true),
        ),
      );
      expect([for (final c in calls) c.title], ['قراءة', 'قراءة']);
      expect([for (final c in calls) c.body], everyElement('حان وقت عادتك'));
      expect(calls.first.date.location.name, 'Africa/Cairo');
      expect((calls.first.date.day, calls.first.date.hour), (15, 9));
      expect(calls.first.id, NotificationIds.forReminder('h1', today));
      expect(calls.first.mode, AndroidScheduleMode.exactAllowWhileIdle);
    });

    test('cancels the pending ones before scheduling', () async {
      await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0)]),
        texts,
      );

      verifyInOrder([
        plugin.cancelAllPendingNotifications,
        () => android.createNotificationChannel(any()),
        () => plugin.zonedSchedule(
          id: any(named: 'id'),
          title: any(named: 'title'),
          body: any(named: 'body'),
          scheduledDate: any(named: 'scheduledDate'),
          notificationDetails: any(named: 'notificationDetails'),
          androidScheduleMode: any(named: 'androidScheduleMode'),
        ),
      ]);
    });

    test('names the channel in the current language', () async {
      await scheduler().replaceAll(ReminderPlan(reminders: const []), texts);

      final channel =
          verify(() => android.createNotificationChannel(captureAny()))
                  .captured
                  .single
              as AndroidNotificationChannel;
      expect(channel.id, LocalNotificationsScheduler.channelId);
      expect(channel.name, 'تذكير العادات');
      expect(channel.importance, Importance.high);
    });

    test('falls back to inexact alarms and says so', () async {
      when(android.canScheduleExactNotifications)
          .thenAnswer((_) async => false);

      final result = await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0)]),
        texts,
      );

      expect(
        result,
        const Right<Failure, ScheduleReport>(
          ScheduleReport(scheduledCount: 1, isExact: false),
        ),
      );
      expect(calls.single.mode, AndroidScheduleMode.inexactAllowWhileIdle);
    });

    test('adds the refresh notification with its own words', () async {
      await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0)], refreshAt: moment(14)),
        texts,
      );

      final refresh = calls.last;
      expect(refresh.id, NotificationIds.refresh);
      expect(refresh.title, 'افتح Evolo');
      expect(refresh.body, 'عشان تذكيراتك تستمر');
      expect(refresh.date.day, 29);
    });

    test('skips a time that has already passed', () async {
      final result = await scheduler().replaceAll(
        ReminderPlan(
          reminders: [
            reminder(0, time: ReminderTime(7, 59)),
            reminder(1),
          ],
        ),
        texts,
      );

      expect(calls.single.date.day, 16);
      expect(
        result.map((report) => report.scheduledCount),
        const Right<Failure, int>(1),
      );
    });

    test('an empty plan only cancels', () async {
      await scheduler().replaceAll(ReminderPlan(reminders: const []), texts);

      verify(plugin.cancelAllPendingNotifications).called(1);
      expect(calls, isEmpty);
    });

    test('an unknown zone fails and keeps what is pending', () async {
      zoneName = 'Mars/Olympus';

      final result = await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0)]),
        texts,
      );

      expect(
        result,
        const Left<Failure, ScheduleReport>(
          UnknownTimeZoneFailure('Mars/Olympus'),
        ),
      );
      verifyNever(plugin.cancelAllPendingNotifications);
      expect(calls, isEmpty);
    });

    test('accepts an old zone name some devices still report', () async {
      zoneName = 'Asia/Calcutta';

      final result = await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(1)]),
        texts,
      );

      expect(result.isRight(), isTrue);
    });

    test('a platform error becomes a NotificationFailure', () async {
      when(plugin.cancelAllPendingNotifications)
          .thenThrow(PlatformException(code: 'boom'));

      final result = await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0)]),
        texts,
      );

      expect(
        result,
        const Left<Failure, ScheduleReport>(NotificationFailure()),
      );
    });

    test('a failing time zone lookup does not throw', () async {
      final result = await scheduler(
        deviceZoneName: () async => throw PlatformException(code: 'no-zone'),
      ).replaceAll(ReminderPlan(reminders: [reminder(0)]), texts);

      expect(
        result,
        const Left<Failure, ScheduleReport>(NotificationFailure()),
      );
    });

    test('initializes the plugin only once', () async {
      final subject = scheduler();
      final empty = ReminderPlan(reminders: const []);

      await subject.replaceAll(empty, texts);
      await subject.replaceAll(empty, texts);

      verify(() => plugin.initialize(settings: any(named: 'settings')))
          .called(1);
    });
  });

  group('requestNotificationPermission', () {
    for (final (answer, expected) in [
      (true, true),
      (false, false),
      (null, false),
    ]) {
      test('$answer from the system means $expected', () async {
        when(android.requestNotificationsPermission)
            .thenAnswer((_) async => answer);

        expect(
          await scheduler().requestNotificationPermission(),
          Right<Failure, bool>(expected),
        );
      });
    }
  });

  group('checkStatus', () {
    for (final (notifications, exact, expected) in [
      (true, true, (true, true)),
      (true, false, (true, false)),
      (false, true, (false, true)),
      (null, null, (false, false)),
    ]) {
      test('notifications $notifications and exact $exact', () async {
        when(
          android.areNotificationsEnabled,
        ).thenAnswer((_) async => notifications);
        when(
          android.canScheduleExactNotifications,
        ).thenAnswer((_) async => exact);

        expect(
          await scheduler().checkStatus(),
          Right<Failure, NotificationStatus>(
            NotificationStatus(
              notificationsAllowed: expected.$1,
              exactAlarmsAllowed: expected.$2,
            ),
          ),
        );
      });
    }

    test('a platform error becomes a NotificationFailure', () async {
      when(
        android.areNotificationsEnabled,
      ).thenThrow(PlatformException(code: 'boom'));

      expect(
        await scheduler().checkStatus(),
        const Left<Failure, NotificationStatus>(NotificationFailure()),
      );
    });
  });

  group('settings pages', () {
    test('opens the notification settings of the app', () async {
      when(android.openAppNotificationSettings).thenAnswer((_) async => true);

      expect(
        await scheduler().openNotificationSettings(),
        const Right<Failure, Unit>(unit),
      );
      verify(android.openAppNotificationSettings).called(1);
    });

    test('opens the alarms and reminders settings', () async {
      when(android.requestExactAlarmsPermission).thenAnswer((_) async => true);

      expect(
        await scheduler().openExactAlarmSettings(),
        const Right<Failure, Unit>(unit),
      );
      verify(android.requestExactAlarmsPermission).called(1);
    });

    test('a platform error becomes a NotificationFailure', () async {
      when(
        android.openAppNotificationSettings,
      ).thenThrow(PlatformException(code: 'boom'));

      expect(
        await scheduler().openNotificationSettings(),
        const Left<Failure, Unit>(NotificationFailure()),
      );
    });
  });
}

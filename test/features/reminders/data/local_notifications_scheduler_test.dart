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
  String? payload,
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

  const englishTexts = ReminderTexts(
    channelName: 'Habit reminders',
    channelDescription: 'Reminders for your habits',
    reminderBody: 'Time for your habit',
    refreshTitle: 'Open Evolo',
    refreshBody: 'So your reminders continue',
  );

  final today = CalendarDay(2027, 1, 15);
  final nine = ReminderTime(9, 0);
  // 08:00 in Cairo (UTC+2 in January).
  final now = DateTime.utc(2027, 1, 15, 6);

  late _MockPlugin plugin;
  late _MockAndroid android;
  late List<_Call> calls;
  late List<PendingNotificationRequest> pending;
  var zoneName = 'Africa/Cairo';

  LocalNotificationsScheduler scheduler({
    Future<String> Function()? deviceZoneName,
    DateTime Function()? clock,
    void Function()? onNotificationTap,
  }) => LocalNotificationsScheduler(
    plugin: plugin,
    accentColor: const Color(0xFFFF7617),
    deviceZoneName: deviceZoneName ?? () async => zoneName,
    now: clock ?? () => now,
    onNotificationTap: onNotificationTap,
  );

  ReminderMoment moment(int offset, [ReminderTime? time]) =>
      ReminderMoment(day: today.addDays(offset), time: time ?? nine);

  PlannedReminder reminder(int offset, {ReminderTime? time}) => PlannedReminder(
    habitId: 'h1',
    habitName: 'قراءة',
    moment: moment(offset, time),
  );

  int idOf(int offset) =>
      NotificationIds.forReminder('h1', today.addDays(offset));

  /// The plugin now holds what was scheduled so far, as it would after a
  /// real sync. Forgets the calls, so the next ones are the ones to check.
  void settle() {
    pending = [
      for (final call in calls)
        PendingNotificationRequest(
          call.id,
          call.title,
          call.body,
          call.payload,
        ),
    ];
    calls.clear();
  }

  setUp(() {
    zoneName = 'Africa/Cairo';
    plugin = _MockPlugin();
    android = _MockAndroid();
    calls = [];
    pending = [];

    when(
      () => plugin
          .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin
          >(),
    ).thenReturn(android);
    when(
      () => plugin.initialize(
        settings: any(named: 'settings'),
        onDidReceiveNotificationResponse: any(
          named: 'onDidReceiveNotificationResponse',
        ),
      ),
    ).thenAnswer((_) async => true);
    when(plugin.pendingNotificationRequests)
        .thenAnswer((_) async => List.of(pending));
    when(plugin.cancelAllPendingNotifications).thenAnswer((_) async {});
    when(() => plugin.cancel(id: any(named: 'id'))).thenAnswer((_) async {});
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
        payload: any(named: 'payload'),
      ),
    ).thenAnswer((invocation) async {
      final args = invocation.namedArguments;
      calls.add((
        id: args[#id] as int,
        title: args[#title] as String?,
        body: args[#body] as String?,
        date: args[#scheduledDate] as tz.TZDateTime,
        mode: args[#androidScheduleMode] as AndroidScheduleMode,
        payload: args[#payload] as String?,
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
      expect(calls.first.id, idOf(0));
      expect(calls.first.mode, AndroidScheduleMode.exactAllowWhileIdle);
    });

    test('writes the moment and the mode into the payload', () async {
      await scheduler().replaceAll(
        ReminderPlan(reminders: [reminder(0)]),
        texts,
      );

      // 09:00 Cairo on 2027-01-15 is 07:00 UTC.
      final instant = DateTime.utc(2027, 1, 15, 7).millisecondsSinceEpoch;
      expect(calls.single.payload, 'v1|$instant|exact');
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
      expect(calls.single.payload, endsWith('|inexact'));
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
      verifyNever(plugin.pendingNotificationRequests);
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
      when(plugin.pendingNotificationRequests)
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

      verify(
        () => plugin.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse: any(
            named: 'onDidReceiveNotificationResponse',
          ),
        ),
      ).called(1);
    });
  });

  group('tapping a notification', () {
    /// What the scheduler gave the plugin to call on a tap.
    Future<DidReceiveNotificationResponseCallback> handlerOf(
      LocalNotificationsScheduler subject,
    ) async {
      await subject.checkStatus();
      final captured = verify(
        () => plugin.initialize(
          settings: any(named: 'settings'),
          onDidReceiveNotificationResponse: captureAny(
            named: 'onDidReceiveNotificationResponse',
          ),
        ),
      ).captured;
      return captured.single as DidReceiveNotificationResponseCallback;
    }

    const tap = NotificationResponse(
      notificationResponseType: NotificationResponseType.selectedNotification,
    );

    test('calls what the app asked for', () async {
      var taps = 0;
      final handler = await handlerOf(
        scheduler(onNotificationTap: () => taps++),
      );

      handler(tap);
      handler(tap);

      expect(taps, 2);
    });

    test('is harmless when the app asked for nothing', () async {
      final handler = await handlerOf(scheduler());

      expect(() => handler(tap), returnsNormally);
    });
  });

  group('replaceAll compares with what is pending', () {
    ReminderPlan planOf(List<int> offsets) => ReminderPlan(
      reminders: [for (final offset in offsets) reminder(offset)],
    );

    test('schedules all when nothing is pending', () async {
      await scheduler().replaceAll(planOf([0, 1]), texts);

      expect(calls, hasLength(2));
      verifyNever(plugin.cancelAllPendingNotifications);
      verifyNever(() => plugin.cancel(id: any(named: 'id')));
    });

    test('the same plan again changes nothing', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([0, 1]), texts);
      settle();

      final result = await subject.replaceAll(planOf([0, 1]), texts);

      expect(calls, isEmpty);
      verifyNever(plugin.cancelAllPendingNotifications);
      verifyNever(() => plugin.cancel(id: any(named: 'id')));
      // It reports what is pending, not what it just sent.
      expect(
        result,
        const Right<Failure, ScheduleReport>(
          ScheduleReport(scheduledCount: 2, isExact: true),
        ),
      );
    });

    test('cancels only the reminders that left the plan', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([0, 1, 2]), texts);
      settle();

      await subject.replaceAll(planOf([0, 2]), texts);

      expect(calls, isEmpty);
      verify(() => plugin.cancel(id: idOf(1))).called(1);
      verifyNever(() => plugin.cancel(id: idOf(0)));
      verifyNever(() => plugin.cancel(id: idOf(2)));
      verifyNever(plugin.cancelAllPendingNotifications);
    });

    test('schedules only the reminder that is new', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([0]), texts);
      settle();

      await subject.replaceAll(planOf([0, 1]), texts);

      expect(calls.single.id, idOf(1));
      verifyNever(() => plugin.cancel(id: any(named: 'id')));
    });

    test('an edited time is scheduled again under the same id', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([1]), texts);
      settle();

      await subject.replaceAll(
        ReminderPlan(reminders: [reminder(1, time: ReminderTime(10, 30))]),
        texts,
      );

      expect(calls.single.id, idOf(1));
      expect((calls.single.date.hour, calls.single.date.minute), (10, 30));
      verifyNever(() => plugin.cancel(id: any(named: 'id')));
    });

    test('a new language schedules every reminder again', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([0, 1]), texts);
      settle();

      await subject.replaceAll(planOf([0, 1]), englishTexts);

      expect(calls, hasLength(2));
      expect([
        for (final c in calls) c.body,
      ], everyElement('Time for your habit'));
    });

    test('a changed exact permission schedules again', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([0]), texts);
      settle();
      when(android.canScheduleExactNotifications)
          .thenAnswer((_) async => false);

      await subject.replaceAll(planOf([0]), texts);

      expect(calls.single.mode, AndroidScheduleMode.inexactAllowWhileIdle);
    });

    test('a new time zone schedules again, at the new instant', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([2]), texts);
      settle();
      // 09:00 in Tokyo is 00:00 UTC, so the moment differs from Cairo's.
      zoneName = 'Asia/Tokyo';

      await subject.replaceAll(planOf([2]), texts);

      expect(calls.single.date.location.name, 'Asia/Tokyo');
    });

    test('schedules again a notification left by an older format', () async {
      pending = [
        PendingNotificationRequest(idOf(0), 'قراءة', 'حان وقت عادتك', null),
      ];

      await scheduler().replaceAll(planOf([0]), texts);

      expect(calls.single.id, idOf(0));
    });

    test('cancels a pending id the plan never asked for', () async {
      pending = [const PendingNotificationRequest(777, 'old', 'old', null)];

      await scheduler().replaceAll(planOf([0]), texts);

      verify(() => plugin.cancel(id: 777)).called(1);
      expect(calls.single.id, idOf(0));
    });

    test('an empty plan clears everything with one call', () async {
      final subject = scheduler();
      await subject.replaceAll(planOf([0, 1, 2]), texts);
      settle();

      await subject.replaceAll(ReminderPlan(reminders: const []), texts);

      verify(plugin.cancelAllPendingNotifications).called(1);
      verifyNever(() => plugin.cancel(id: any(named: 'id')));
      expect(calls, isEmpty);
    });

    test('an empty plan with nothing pending does nothing', () async {
      await scheduler().replaceAll(ReminderPlan(reminders: const []), texts);

      verifyNever(plugin.cancelAllPendingNotifications);
      verifyNever(() => plugin.cancel(id: any(named: 'id')));
      expect(calls, isEmpty);
    });

    test('a reminder whose time has passed is no longer kept', () async {
      await scheduler().replaceAll(planOf([0]), texts);
      settle();

      // 10:00 in Cairo: the 09:00 reminder should have fired already.
      final later = DateTime.utc(2027, 1, 15, 8);
      await scheduler(clock: () => later).replaceAll(planOf([0]), texts);

      verify(plugin.cancelAllPendingNotifications).called(1);
      expect(calls, isEmpty);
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
        when(android.areNotificationsEnabled)
            .thenAnswer((_) async => notifications);
        when(android.canScheduleExactNotifications)
            .thenAnswer((_) async => exact);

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
      when(android.areNotificationsEnabled)
          .thenThrow(PlatformException(code: 'boom'));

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
      when(android.openAppNotificationSettings)
          .thenThrow(PlatformException(code: 'boom'));

      expect(
        await scheduler().openNotificationSettings(),
        const Left<Failure, Unit>(NotificationFailure()),
      );
    });
  });
}

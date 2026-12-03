import 'dart:ui' show Color;

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/errors/guard.dart';
import 'package:evolo/features/reminders/data/notification_ids.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:fpdart/fpdart.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

/// [ReminderScheduler] on top of `flutter_local_notifications`. Apart from the
/// DI, the only file in the app that imports the plugin.
class LocalNotificationsScheduler implements ReminderScheduler {
  new({
    required this._plugin,
    required this._accentColor,
    this._deviceZoneName = _readDeviceZoneName,
    this._now = DateTime.now,
    this._onNotificationTap,
  });

  static const String channelId = 'habit_reminders';

  /// `res/drawable/ic_stat_evolo.xml`.
  static const String _icon = 'ic_stat_evolo';

  /// A time this close may be in the past by the time the plugin checks it,
  /// and the plugin throws for a past time.
  static const Duration _minimumLead = Duration(seconds: 5);

  final FlutterLocalNotificationsPlugin _plugin;
  final Color _accentColor;
  final Future<String> Function() _deviceZoneName;
  final DateTime Function() _now;

  /// Called when the user taps a notification while the app is alive. When
  /// the tap starts the app, the app opens on its first screen anyway.
  final void Function()? _onNotificationTap;

  bool _pluginReady = false;
  bool _zonesLoaded = false;

  static Future<String> _readDeviceZoneName() async =>
      (await FlutterTimezone.getLocalTimezone()).identifier;

  /// The instant a wall-clock [moment] happens in [location]. A time skipped
  /// by a clock change moves to just after the gap.
  static tz.TZDateTime instantOf(ReminderMoment moment, tz.Location location) {
    return tz.TZDateTime(
      location,
      moment.day.year,
      moment.day.month,
      moment.day.day,
      moment.time.hour,
      moment.time.minute,
    );
  }

  @override
  Future<Either<Failure, bool>> requestNotificationPermission() {
    return _run(() async {
      final android = await _android();
      final granted = await android.requestNotificationsPermission();
      return Right(granted ?? false);
    });
  }

  @override
  Future<Either<Failure, NotificationStatus>> checkStatus() {
    return _run(() async {
      final android = await _android();
      final notificationsAllowed = await android.areNotificationsEnabled();
      final exactAllowed = await android.canScheduleExactNotifications();
      return Right(
        NotificationStatus(
          notificationsAllowed: notificationsAllowed ?? false,
          exactAlarmsAllowed: exactAllowed ?? false,
        ),
      );
    });
  }

  @override
  Future<Either<Failure, Unit>> openNotificationSettings() {
    return _run(() async {
      final android = await _android();
      await android.openAppNotificationSettings();
      return const Right(unit);
    });
  }

  @override
  Future<Either<Failure, Unit>> openExactAlarmSettings() {
    return _run(() async {
      final android = await _android();
      await android.requestExactAlarmsPermission();
      return const Right(unit);
    });
  }

  /// Why it compares instead of cancelling everything and starting again: the
  /// plugin reads and rewrites its whole list of scheduled notifications on
  /// every call, so a full rebuild of 200 reminders took seconds on a debug
  /// build. Most syncs change a few reminders (one habit completed, one time
  /// edited), and those are the only ones that now cost anything.
  ///
  /// A sync that stops half way (an error, the app killed) is not a problem:
  /// the next one compares again and finishes the job.
  @override
  Future<Either<Failure, ScheduleReport>> replaceAll(
    ReminderPlan plan,
    ReminderTexts texts,
  ) {
    return _run(() async {
      final android = await _android();

      // Before touching anything: if the zone cannot be read, the reminders
      // already pending (which carry their own zone) are better than none.
      final zoneName = await _deviceZoneName();
      final location = _locationNamed(zoneName);
      if (location == null) return Left(UnknownTimeZoneFailure(zoneName));

      // Asked every time: the user can take the permission back in settings.
      final isExact = await android.canScheduleExactNotifications() ?? false;

      final wanted = _wanted(plan, texts, location, isExact: isExact);
      final pending = {
        for (final request in await _plugin.pendingNotificationRequests())
          request.id: request,
      };

      await _cancelUnwanted(pending.keys, keep: wanted.keys);

      // Creating an existing channel only renames it, which is how its name
      // follows a language change.
      await android.createNotificationChannel(
        AndroidNotificationChannel(
          channelId,
          texts.channelName,
          description: texts.channelDescription,
          importance: Importance.high,
        ),
      );

      for (final MapEntry(key: id, value: reminder) in wanted.entries) {
        final current = pending[id];
        if (current != null && reminder.matches(current)) continue;
        await _plugin.zonedSchedule(
          id: id,
          title: reminder.title,
          body: reminder.body,
          scheduledDate: reminder.instant,
          notificationDetails: _details(texts),
          androidScheduleMode: isExact
              ? AndroidScheduleMode.exactAllowWhileIdle
              : AndroidScheduleMode.inexactAllowWhileIdle,
          payload: reminder.payload,
        );
      }

      return Right(
        ScheduleReport(scheduledCount: wanted.length, isExact: isExact),
      );
    });
  }

  /// Everything the plan asks for, by notification id, in firing order. A time
  /// too close to now is left out here, so it is also cancelled if pending.
  Map<int, _WantedNotification> _wanted(
    ReminderPlan plan,
    ReminderTexts texts,
    tz.Location location, {
    required bool isExact,
  }) {
    final earliest = _now().add(_minimumLead);
    final wanted = <int, _WantedNotification>{};

    void add(
      ReminderMoment moment, {
      required int id,
      required String title,
      required String body,
    }) {
      final instant = instantOf(moment, location);
      if (!instant.isAfter(earliest)) return;
      wanted[id] = _WantedNotification(
        instant: instant,
        title: title,
        body: body,
        isExact: isExact,
      );
    }

    for (final reminder in plan.reminders) {
      add(
        reminder.moment,
        id: NotificationIds.forReminder(reminder.habitId, reminder.moment.day),
        title: reminder.habitName,
        body: texts.reminderBody,
      );
    }
    if (plan.refreshAt case final refreshAt?) {
      add(
        refreshAt,
        id: NotificationIds.refresh,
        title: texts.refreshTitle,
        body: texts.refreshBody,
      );
    }
    return wanted;
  }

  /// Cancels the pending ids not in [keep]. When nothing is kept, one call
  /// clears them all instead of one call each.
  Future<void> _cancelUnwanted(
    Iterable<int> pending, {
    required Iterable<int> keep,
  }) async {
    if (pending.isEmpty) return;
    if (keep.isEmpty) {
      await _plugin.cancelAllPendingNotifications();
      return;
    }
    final kept = keep.toSet();
    for (final id in pending.where((id) => !kept.contains(id))) {
      await _plugin.cancel(id: id);
    }
  }

  /// Debug tool: shows a notification at once, to check the permission, the
  /// channel and the icon apart from scheduling.
  Future<Either<Failure, Unit>> showNow({
    required String title,
    required ReminderTexts texts,
  }) {
    return _run(() async {
      await _android();
      await _plugin.show(
        id: NotificationIds.test,
        title: title,
        body: texts.reminderBody,
        notificationDetails: _details(texts),
      );
      return const Right(unit);
    });
  }

  /// Debug tool: how many notifications the plugin still has pending.
  Future<Either<Failure, int>> pendingCount() {
    return _run(() async {
      await _android();
      final pending = await _plugin.pendingNotificationRequests();
      return Right(pending.length);
    });
  }

  NotificationDetails _details(ReminderTexts texts) {
    return NotificationDetails(
      android: AndroidNotificationDetails(
        channelId,
        texts.channelName,
        channelDescription: texts.channelDescription,
        importance: Importance.high,
        priority: Priority.high,
        category: AndroidNotificationCategory.reminder,
        color: _accentColor,
      ),
    );
  }

  /// Initializes the plugin on first use, so app start does not pay for it.
  Future<AndroidFlutterLocalNotificationsPlugin> _android() async {
    final android = _plugin
        .resolvePlatformSpecificImplementation<
          AndroidFlutterLocalNotificationsPlugin
        >();
    // Only Android is built so far; iOS needs its own setup.
    if (android == null) throw UnsupportedError('Reminders need Android');

    if (!_pluginReady) {
      await _plugin.initialize(
        settings: const InitializationSettings(
          android: AndroidInitializationSettings(_icon),
        ),
        onDidReceiveNotificationResponse: (_) => _onNotificationTap?.call(),
      );
      _pluginReady = true;
    }
    return android;
  }

  /// Null when the database has no zone of that name. The `latest_all`
  /// database is used because some devices still report old names such as
  /// `Asia/Calcutta`.
  tz.Location? _locationNamed(String name) {
    if (!_zonesLoaded) {
      tz_data.initializeTimeZones();
      _zonesLoaded = true;
    }
    return tz.timeZoneDatabase.locations[name];
  }

  Future<Either<Failure, T>> _run<T>(
    Future<Either<Failure, T>> Function() action,
  ) {
    return guard(
      action,
      onException: (error) => NotificationFailure(cause: error),
    );
  }
}

/// One notification the plan asks for, and how to tell whether the system
/// already holds exactly that.
class _WantedNotification {
  new({
    required this.instant,
    required this.title,
    required this.body,
    required bool isExact,
  }) : payload = _payloadOf(instant, isExact: isExact);

  final tz.TZDateTime instant;
  final String title;
  final String body;

  /// The system does not tell us when a pending notification fires, so it is
  /// written into the notification itself. It holds the exact moment (a zone
  /// change moves it) and whether the alarm is exact (a permission change
  /// flips it). `v1` lets a later format replace this one: a notification
  /// with any other payload, or none, is simply scheduled again.
  final String payload;

  static String _payloadOf(tz.TZDateTime instant, {required bool isExact}) =>
      'v1|${instant.millisecondsSinceEpoch}|${isExact ? 'exact' : 'inexact'}';

  /// The words are compared too, so a language change schedules again.
  bool matches(PendingNotificationRequest pending) =>
      pending.payload == payload &&
      pending.title == title &&
      pending.body == body;
}

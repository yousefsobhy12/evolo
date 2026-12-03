import 'dart:async';
import 'dart:math';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_plan.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/entities/schedule_report.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:fpdart/fpdart.dart';

/// Records what it is asked to schedule. [gate] holds a call open, so a test
/// can change the data while a sync is in progress.
class FakeReminderScheduler implements ReminderScheduler {
  final List<ReminderPlan> plans = [];
  final List<ReminderTexts> texts = [];
  Completer<void>? gate;
  Either<Failure, ScheduleReport>? result;
  Error? throws;

  int _running = 0;
  int maxRunning = 0;

  @override
  Future<Either<Failure, ScheduleReport>> replaceAll(
    ReminderPlan plan,
    ReminderTexts words,
  ) async {
    _running++;
    maxRunning = max(maxRunning, _running);
    plans.add(plan);
    texts.add(words);
    final held = gate;
    if (held != null) await held.future;
    _running--;
    if (throws case final error?) throw error;
    return result ??
        Right(
          ScheduleReport(scheduledCount: plan.reminders.length, isExact: true),
        );
  }

  @override
  Future<Either<Failure, bool>> requestNotificationPermission() =>
      throw UnimplementedError('sync must never ask for the permission');

  @override
  Future<Either<Failure, NotificationStatus>> checkStatus() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> openNotificationSettings() =>
      throw UnimplementedError();

  @override
  Future<Either<Failure, Unit>> openExactAlarmSettings() =>
      throw UnimplementedError();
}

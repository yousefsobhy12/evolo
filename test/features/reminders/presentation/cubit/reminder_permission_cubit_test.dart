import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_permission_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

class MockReminderScheduler extends Mock implements ReminderScheduler;

void main() {
  late MockReminderScheduler scheduler;
  late ReminderPermissionCubit cubit;

  setUp(() {
    scheduler = MockReminderScheduler();
    cubit = ReminderPermissionCubit(scheduler);
    addTearDown(cubit.close);
  });

  void stubStatus({required bool allowed}) =>
      when(scheduler.checkStatus).thenAnswer(
        (_) async => Right<Failure, NotificationStatus>(
          NotificationStatus(
            notificationsAllowed: allowed,
            exactAlarmsAllowed: true,
          ),
        ),
      );

  void stubRequest(Either<Failure, bool> answer) =>
      when(scheduler.requestNotificationPermission)
          .thenAnswer((_) async => answer);

  void stubStatusFailure() => when(scheduler.checkStatus).thenAnswer(
    (_) async => const Left<Failure, NotificationStatus>(UnexpectedFailure()),
  );

  test('starts unknown', () {
    expect(cubit.state, ReminderPermission.unknown);
  });

  test('check reads and never asks', () async {
    stubStatus(allowed: false);

    await cubit.check();

    expect(cubit.state, ReminderPermission.denied);
    verifyNever(scheduler.requestNotificationPermission);
  });

  test('request does not ask when already allowed', () async {
    stubStatus(allowed: true);

    await cubit.request();

    expect(cubit.state, ReminderPermission.allowed);
    verifyNever(scheduler.requestNotificationPermission);
  });

  for (final answer in [true, false]) {
    test('request asks, and the answer is $answer', () async {
      stubStatus(allowed: false);
      stubRequest(Right<Failure, bool>(answer));

      await cubit.request();

      expect(
        cubit.state,
        answer ? ReminderPermission.allowed : ReminderPermission.denied,
      );
    });
  }

  test('a failed check is a failed check, not an unknown one', () async {
    stubStatusFailure();

    await cubit.check();

    expect(cubit.state, ReminderPermission.checkFailed);
    verifyNever(scheduler.requestNotificationPermission);
  });

  test('a failed check can be retried', () async {
    stubStatusFailure();
    await cubit.check();
    expect(cubit.state, ReminderPermission.checkFailed);

    stubStatus(allowed: false);
    await cubit.check();

    expect(cubit.state, ReminderPermission.denied);
  });

  test('a failed request is a failed check', () async {
    stubStatus(allowed: false);
    stubRequest(const Left<Failure, bool>(UnexpectedFailure()));

    await cubit.request();

    expect(cubit.state, ReminderPermission.checkFailed);
  });

  test('request asks even when the first check fails', () async {
    stubStatusFailure();
    stubRequest(const Right<Failure, bool>(true));

    await cubit.request();

    expect(cubit.state, ReminderPermission.allowed);
  });

  test('only one request at a time', () async {
    stubStatus(allowed: false);
    final dialog = Completer<Either<Failure, bool>>();
    when(scheduler.requestNotificationPermission)
        .thenAnswer((_) => dialog.future);

    final first = cubit.request();
    final second = cubit.request();
    await cubit.check();
    dialog.complete(const Right<Failure, bool>(true));
    await Future.wait([first, second]);

    verify(scheduler.requestNotificationPermission).called(1);
    verify(scheduler.checkStatus).called(1);
    expect(cubit.state, ReminderPermission.allowed);
  });

  test('closing while the dialog is open is safe', () async {
    stubStatus(allowed: false);
    final dialog = Completer<Either<Failure, bool>>();
    when(scheduler.requestNotificationPermission)
        .thenAnswer((_) => dialog.future);

    final pending = cubit.request();
    await cubit.close();
    dialog.complete(const Right<Failure, bool>(true));

    await expectLater(pending, completes);
  });
}

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/digit_style_scope.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_permission_cubit.dart';
import 'package:evolo/features/reminders/presentation/widgets/habit_reminder_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/pump_app.dart';

class _MockScheduler extends Mock implements ReminderScheduler;

void main() {
  setUpAll(initializeTestLocales);

  Future<void> pump(
    WidgetTester tester, {
    required Locale locale,
    required DigitStyle digitStyle,
  }) async {
    final scheduler = _MockScheduler();
    when(scheduler.checkStatus).thenAnswer(
      (_) async => const Right<Failure, NotificationStatus>(
        NotificationStatus(
          notificationsAllowed: true,
          exactAlarmsAllowed: true,
        ),
      ),
    );
    final cubit = ReminderPermissionCubit(scheduler);
    addTearDown(cubit.close);
    await pumpApp(
      tester,
      locale: locale,
      home: Scaffold(
        body: DigitStyleScope(
          digitStyle: digitStyle,
          child: BlocProvider.value(
            value: cubit,
            child: HabitReminderField(
              time: ReminderTime(9, 30),
              enabled: true,
              onToggled: (_) {},
              onTimeChanged: (_) {},
            ),
          ),
        ),
      ),
    );
    await tester.tap(find.byIcon(Icons.schedule));
    await tester.pumpAndSettle();
    expect(find.byType(TimePickerDialog), findsOneWidget);
  }

  testWidgets('the picker follows Arabic-Indic digits when picked', (
    tester,
  ) async {
    await pump(
      tester,
      locale: const Locale('ar'),
      digitStyle: DigitStyle.arabicIndic,
    );

    // The hour and minute boxes of the stock picker, in Arabic-Indic.
    expect(find.text('٩'), findsWidgets);
    expect(find.text('٣٠'), findsWidgets);
    expect(find.text('9'), findsNothing);
  });

  testWidgets('the picker keeps Latin digits by default in Arabic', (
    tester,
  ) async {
    await pump(
      tester,
      locale: const Locale('ar'),
      digitStyle: DigitStyle.latin,
    );

    expect(find.text('9'), findsWidgets);
    expect(find.text('٩'), findsNothing);
  });
}

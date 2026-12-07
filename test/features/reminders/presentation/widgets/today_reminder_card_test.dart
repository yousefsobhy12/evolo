import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:evolo/features/reminders/presentation/widgets/reminder_card.dart';
import 'package:evolo/features/reminders/presentation/widgets/today_reminder_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/pump_app.dart';

class MockReminderPromptCubit extends MockCubit<ReminderPrompt>
    implements ReminderPromptCubit;

void main() {
  late MockReminderPromptCubit cubit;

  setUpAll(initializeTestLocales);

  setUp(() {
    cubit = MockReminderPromptCubit();
    when(cubit.dismissSetUp).thenAnswer((_) async {});
    when(cubit.openSettings).thenAnswer((_) async {});
    when(() => cubit.retrySync()).thenAnswer((_) {});
  });

  Future<void> pump(
    WidgetTester tester,
    ReminderPrompt prompt, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    whenListen(
      cubit,
      const Stream<ReminderPrompt>.empty(),
      initialState: prompt,
    );
    await pumpApp(
      tester,
      home: Scaffold(
        body: SingleChildScrollView(
          child: BlocProvider<ReminderPromptCubit>.value(
            value: cubit,
            child: const TodayReminderCard(),
          ),
        ),
      ),
      locale: locale,
      textScale: textScale,
    );
  }

  testWidgets('takes no room when there is nothing to say', (tester) async {
    await pump(tester, ReminderPrompt.none);

    expect(find.byType(ReminderCard), findsNothing);
    expect(tester.getSize(find.byType(TodayReminderCard)).height, 0);
  });

  testWidgets('the invitation can be closed', (tester) async {
    await pump(tester, ReminderPrompt.setUp);

    await tester.tap(find.text('Not now'));

    verify(cubit.dismissSetUp).called(1);
  });

  for (final (prompt, title, action) in [
    (ReminderPrompt.notificationsOff, 'Notifications are off', 'Open settings'),
    (ReminderPrompt.inexact, 'Reminders may arrive late', 'Allow'),
  ]) {
    testWidgets('$prompt opens settings and cannot be closed', (tester) async {
      await pump(tester, prompt);

      expect(find.text(title), findsOneWidget);
      expect(find.text('Not now'), findsNothing);
      await tester.tap(find.text(action));

      verify(cubit.openSettings).called(1);
    });
  }

  testWidgets('fits a 360 wide phone in Arabic x1.5', (tester) async {
    await pump(
      tester,
      ReminderPrompt.setUp,
      locale: const Locale('ar'),
      textScale: 1.5,
    );

    expect(tester.takeException(), isNull);
  });

  testWidgets('a failed sync shows the warning with a retry action', (
    tester,
  ) async {
    await pump(tester, ReminderPrompt.syncFailed);

    expect(find.text("Reminders couldn't sync"), findsOneWidget);
    expect(find.text('Try again'), findsOneWidget);
    expect(find.text('Not now'), findsNothing);
    await tester.tap(find.text('Try again'));

    verify(() => cubit.retrySync()).called(1);
  });

  testWidgets('the sync warning fits a 360 wide phone in Arabic x1.5', (
    tester,
  ) async {
    await pump(
      tester,
      ReminderPrompt.syncFailed,
      locale: const Locale('ar'),
      textScale: 1.5,
    );

    expect(find.text('تعذّرت مزامنة التذكيرات'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

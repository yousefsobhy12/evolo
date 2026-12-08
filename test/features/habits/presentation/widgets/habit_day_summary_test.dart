import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_day_summary.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  // 2026-03-18 is a Wednesday.
  CalendarDay march(int day) => CalendarDay(2026, 3, day);

  HabitHistory history() => const GetHabitHistory()(
    habit: Habit(
      id: 'h1',
      name: 'Drink water',
      iconKey: 'water',
      color: HabitColor.orange,
      dailyTarget: 8,
      schedule: HabitSchedule(Weekday.values.toSet()..remove(Weekday.friday)),
      createdAt: DateTime(2026, 3, 1, 12),
    ),
    completions: [
      for (final day in [1, 2, 3, 4, 5, 7, 8, 12])
        Completion(habitId: 'h1', day: march(day), count: 8, target: 8),
    ],
    today: march(18),
    firstDay: Weekday.saturday,
  );

  HabitHistoryDay day(int number) => history().weeks
      .expand((week) => week)
      .singleWhere((entry) => entry.day == march(number));

  Future<void> pumpSummary(
    WidgetTester tester,
    ValueNotifier<HabitHistoryDay> current, {
    bool disableAnimations = false,
  }) {
    return pumpApp(
      tester,
      disableAnimations: disableAnimations,
      home: Scaffold(
        body: ValueListenableBuilder<HabitHistoryDay>(
          valueListenable: current,
          builder: (_, value, _) =>
              HabitDaySummary(day: value, showYear: false),
        ),
      ),
    );
  }

  group('the day swaps', () {
    testWidgets('picking another day swaps the text with motion', (
      tester,
    ) async {
      final current = ValueNotifier<HabitHistoryDay>(day(18));
      addTearDown(current.dispose);
      await pumpSummary(tester, current);
      await tester.pumpAndSettle();
      expect(find.textContaining('March 18'), findsOneWidget);

      current.value = day(12);
      await tester.pump();
      await tester.pump(AppMotion.select ~/ 2);

      // Mid-swap: both days are on screen.
      expect(find.textContaining('March 18'), findsOneWidget);
      expect(find.textContaining('March 12'), findsOneWidget);

      await tester.pumpAndSettle();
      expect(find.textContaining('March 18'), findsNothing);
      expect(find.textContaining('March 12'), findsOneWidget);
    });

    testWidgets('with Reduce Motion the day swaps at once', (tester) async {
      final current = ValueNotifier<HabitHistoryDay>(day(18));
      addTearDown(current.dispose);
      await pumpSummary(tester, current, disableAnimations: true);
      await tester.pumpAndSettle();

      current.value = day(12);
      await tester.pump();

      expect(find.textContaining('March 18'), findsNothing);
      expect(find.textContaining('March 12'), findsOneWidget);
    });
  });
}

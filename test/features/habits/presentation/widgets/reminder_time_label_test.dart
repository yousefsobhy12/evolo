import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/entities/today_item.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_summary_card.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_timeline_row.dart';
import 'package:evolo/features/habits/presentation/widgets/reminder_time_label.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/habit_fixtures.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  // The worst case: a counter with a long name, a streak at risk and freezes.
  final base = todayItem(
    name: 'Drink a full glass of water before every single meal',
    count: 3,
    target: 8,
    streak: 12,
    freezes: 2,
    atRisk: true,
  );

  Habit habit({ReminderTime? time}) =>
      base.habit.copyWith(reminderTime: () => time);

  Widget todayRow(Habit habit) => HabitTimelineRow(
    item: TodayItem(
      habit: habit,
      count: base.count,
      target: base.target,
      streak: base.streak,
    ),
    isFirst: true,
    isLast: true,
    onTap: () {},
    onDecrement: () {},
  );

  Widget summary(Habit habit) =>
      HabitSummaryCard(habit: habit, onPressed: () {});

  Future<void> pump(
    WidgetTester tester,
    Widget card, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => pumpApp(
    tester,
    home: Scaffold(
      body: Align(
        alignment: Alignment.topCenter,
        child: Padding(padding: const EdgeInsets.all(20), child: card),
      ),
    ),
    locale: locale,
    textScale: textScale,
  );

  for (final (name, build) in [('Today', todayRow), ('All habits', summary)]) {
    group('the $name card', () {
      testWidgets('shows the reminder time', (tester) async {
        await pump(tester, build(habit(time: ReminderTime(18, 30))));

        expect(find.byType(ReminderTimeLabel), findsOneWidget);
        expect(find.textContaining('6:30'), findsOneWidget);
      });

      testWidgets('shows nothing without a reminder', (tester) async {
        await pump(tester, build(habit()));

        expect(find.byType(ReminderTimeLabel), findsNothing);
      });

      for (final locale in [const Locale('en'), const Locale('ar')]) {
        testWidgets('fits 360 at x1.5 in ${locale.languageCode}', (
          tester,
        ) async {
          await pump(
            tester,
            build(habit(time: ReminderTime(23, 59))),
            locale: locale,
            textScale: 1.5,
          );

          expect(tester.takeException(), isNull);
        });
      }
    });
  }
}

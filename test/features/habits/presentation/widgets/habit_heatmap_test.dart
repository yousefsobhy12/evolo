import 'package:evolo/core/theme/app_colors.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap_cell.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap_legend.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  // 2026-03-18 is a Wednesday. Its week starts on Saturday the 14th.
  CalendarDay march(int day) => CalendarDay(2026, 3, day);

  /// A goal of 8, created on Sunday March 1, never due on Fridays (the 6th
  /// and the 13th). Seven due days are complete (1-5, 7, 8), which earns a
  /// freeze, and the 9th spends it. The 10th is under half, the 11th is half,
  /// the 12th is complete and the 14th is missed.
  HabitHistory history({DateTime? createdAt}) => const GetHabitHistory()(
    habit: Habit(
      id: 'h1',
      name: 'Drink water',
      iconKey: 'water',
      color: HabitColor.orange,
      dailyTarget: 8,
      schedule: HabitSchedule(Weekday.values.toSet()..remove(Weekday.friday)),
      createdAt: createdAt ?? DateTime(2026, 3, 1, 12),
    ),
    completions: [
      for (final day in [1, 2, 3, 4, 5, 7, 8, 12])
        Completion(habitId: 'h1', day: march(day), count: 8, target: 8),
      Completion(habitId: 'h1', day: march(10), count: 3, target: 8),
      Completion(habitId: 'h1', day: march(11), count: 4, target: 8),
    ],
    today: march(18),
    firstDay: Weekday.saturday,
  );

  final picked = <CalendarDay>[];
  setUp(picked.clear);

  Future<void> pumpHeatmap(
    WidgetTester tester, {
    HabitHistory? data,
    CalendarDay? selectedDay,
    CalendarDay? previousDay,
    CalendarDay? nextDay,
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) => pumpApp(
    tester,
    locale: locale,
    brightness: brightness,
    textScale: textScale,
    home: Scaffold(
      body: Padding(
        // The room the card leaves on the narrowest phone.
        padding: const EdgeInsetsDirectional.all(32),
        child: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              HabitHeatmap(
                history: data ?? history(),
                selectedDay: selectedDay,
                onSelectDay: picked.add,
                previousDay: previousDay,
                nextDay: nextDay,
              ),
              const HabitHeatmapLegend(showPartial: true),
            ],
          ),
        ),
      ),
    ),
  );

  Finder slot(CalendarDay day) => find.byKey(HabitHeatmap.cellKey(day));

  Color? fillOf(WidgetTester tester, CalendarDay day) {
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.descendant(
          of: slot(day),
          matching: find.byType(HabitHeatmapCell),
        ),
        matching: find.byType(DecoratedBox),
      ),
    );
    return (boxes.firstOrNull?.decoration as BoxDecoration?)?.color;
  }

  /// The 1px outline of a cell, if it has one.
  Border? borderOf(WidgetTester tester, CalendarDay day) {
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.descendant(
          of: slot(day),
          matching: find.byType(HabitHeatmapCell),
        ),
        matching: find.byType(DecoratedBox),
      ),
    );
    return (boxes.firstOrNull?.decoration as BoxDecoration?)?.border as Border?;
  }

  /// The full decoration of a cell, if it draws one.
  BoxDecoration? decorationOf(WidgetTester tester, CalendarDay day) {
    final boxes = tester.widgetList<DecoratedBox>(
      find.descendant(
        of: find.descendant(
          of: slot(day),
          matching: find.byType(HabitHeatmapCell),
        ),
        matching: find.byType(DecoratedBox),
      ),
    );
    return boxes.firstOrNull?.decoration as BoxDecoration?;
  }

  group('colors', () {
    for (final (brightness, colors) in [
      (Brightness.light, AppColors.light),
      (Brightness.dark, AppColors.dark),
    ]) {
      testWidgets('each status has its token in ${brightness.name}', (
        tester,
      ) async {
        await pumpHeatmap(tester, brightness: brightness);

        expect(fillOf(tester, march(1)), colors.heatFull);
        expect(fillOf(tester, march(10)), colors.heatLow);
        expect(fillOf(tester, march(11)), colors.heatMid);
        expect(fillOf(tester, march(14)), colors.heatEmpty); // missed
        expect(fillOf(tester, march(9)), colors.heatEmpty); // frozen
        expect(fillOf(tester, march(13)), colors.heatEmpty); // rest
      });
    }

    testWidgets('only empty cells carry the outline and shadow', (
      tester,
    ) async {
      await pumpHeatmap(tester);

      final empty = borderOf(tester, march(14)); // missed
      expect(empty, isNotNull);
      expect(empty!.top.width, 1);
      expect(empty.top.color, AppColors.light.outline);
      expect(decorationOf(tester, march(14))?.boxShadow, isNotEmpty);
      // A filled cell has no border or shadow of its own.
      expect(borderOf(tester, march(1)), isNull);
      expect(decorationOf(tester, march(1))?.boxShadow, isNull);
    });

    testWidgets('a covered partial day shows its shade, not a snowflake', (
      tester,
    ) async {
      // March 9, which a freeze covered, now has 6 of 8.
      final data = const GetHabitHistory()(
        habit: Habit(
          id: 'h1',
          name: 'Drink water',
          iconKey: 'water',
          color: HabitColor.orange,
          dailyTarget: 8,
          schedule: HabitSchedule(
            Weekday.values.toSet()..remove(Weekday.friday),
          ),
          createdAt: DateTime(2026, 3, 1, 12),
        ),
        completions: [
          for (final day in [1, 2, 3, 4, 5, 7, 8])
            Completion(habitId: 'h1', day: march(day), count: 8, target: 8),
          Completion(habitId: 'h1', day: march(9), count: 6, target: 8),
        ],
        today: march(18),
        firstDay: Weekday.saturday,
      );
      expect(data.streak.frozenDays, [march(9)]);

      await pumpHeatmap(tester, data: data);

      expect(fillOf(tester, march(9)), AppColors.light.heatMid);
      expect(
        find.descendant(
          of: slot(march(9)),
          matching: find.byIcon(Icons.ac_unit),
        ),
        findsNothing,
      );
    });

    testWidgets('only a frozen day has a snowflake', (tester) async {
      await pumpHeatmap(tester);

      final snowflake = find.byIcon(Icons.ac_unit);
      expect(
        find.descendant(of: slot(march(9)), matching: snowflake),
        findsOneWidget,
      );
      expect(
        find.descendant(of: slot(march(14)), matching: snowflake),
        findsNothing,
      );
    });

    testWidgets('every untouched day is its own empty square', (tester) async {
      await pumpHeatmap(tester);

      // Before the habit, a rest day, missed, still open today and a
      // future day all draw the same white empty square, outlined and
      // shadowed so each day is individually visible on the card.
      for (final day in [
        CalendarDay(2026, 2, 28),
        march(13),
        march(14),
        march(18),
        march(19),
      ]) {
        expect(fillOf(tester, day), AppColors.light.heatEmpty, reason: '$day');
        expect(borderOf(tester, day), isNotNull, reason: '$day');
        expect(
          decorationOf(tester, day)?.boxShadow,
          isNotEmpty,
          reason: '$day',
        );
      }
      expect(AppColors.light.heatEmpty, AppColors.light.surface);
    });
  });

  group('layout', () {
    testWidgets('a week is a column, Saturday on top', (tester) async {
      await pumpHeatmap(tester);

      final saturday = tester.getCenter(slot(march(14)));
      final sunday = tester.getCenter(slot(march(15)));
      expect(sunday.dx, saturday.dx);
      expect(sunday.dy, saturday.dy + HabitHeatmap.pitch);
    });

    testWidgets('older weeks are on the left in English', (tester) async {
      await pumpHeatmap(tester);

      expect(
        tester.getCenter(slot(march(11))).dx,
        lessThan(tester.getCenter(slot(march(18))).dx),
      );
    });

    testWidgets('older weeks are on the right in Arabic', (tester) async {
      await pumpHeatmap(tester, locale: const Locale('ar'));

      expect(
        tester.getCenter(slot(march(11))).dx,
        greaterThan(tester.getCenter(slot(march(18))).dx),
      );
    });

    for (final locale in const [Locale('en'), Locale('ar')]) {
      testWidgets('a long history opens on today (${locale.languageCode})', (
        tester,
      ) async {
        final long = history(createdAt: DateTime(2025, 1, 1, 12));
        await pumpHeatmap(tester, data: long, locale: locale);

        final today = tester.getCenter(slot(march(18)));
        expect(today.dx, inInclusiveRange(0, 360));

        final oldest = tester.getCenter(slot(long.weeks.first.first.day));
        expect(oldest.dx < 0 || oldest.dx > 360, isTrue);
      });
    }

    // Older weeks come from the start side: drag right in English, left in
    // Arabic.
    for (final (locale, drag) in const [
      (Locale('en'), 300.0),
      (Locale('ar'), -300.0),
    ]) {
      testWidgets('dragging shows older weeks (${locale.languageCode})', (
        tester,
      ) async {
        final long = history(createdAt: DateTime(2025, 1, 1, 12));
        await pumpHeatmap(tester, data: long, locale: locale);
        final before = tester.getCenter(slot(march(18))).dx;

        await tester.drag(
          find.descendant(
            of: find.byType(HabitHeatmap),
            matching: find.byType(SingleChildScrollView),
          ),
          Offset(drag, 0),
        );
        await tester.pumpAndSettle();

        final moved = tester.getCenter(slot(march(18))).dx - before;
        expect(moved.sign, drag.sign);
        expect(moved.abs(), greaterThan(200));
      });
    }

    testWidgets('no overflow in Arabic, Dark, with a big font', (tester) async {
      await pumpHeatmap(
        tester,
        locale: const Locale('ar'),
        brightness: Brightness.dark,
        textScale: 1.5,
      );

      expect(tester.takeException(), isNull);
    });
  });

  group('pressing', () {
    testWidgets('a judged day is reported', (tester) async {
      await pumpHeatmap(tester);

      await tester.tap(slot(march(14)));

      expect(picked, [march(14)]);
    });

    testWidgets('blank days are not', (tester) async {
      await pumpHeatmap(tester);

      await tester.tap(slot(march(19)), warnIfMissed: false);
      await tester.tap(slot(CalendarDay(2026, 2, 28)), warnIfMissed: false);

      expect(picked, isEmpty);
    });
  });

  group('accessibility', () {
    testWidgets('the grid is spoken as one summary', (tester) async {
      final handle = tester.ensureSemantics();
      final data = history();
      await pumpHeatmap(tester, data: data);

      expect(
        find.bySemanticsLabel(
          RegExp(
            'Days completed: ${data.countOf(HabitDayStatus.completed)}, '
            'partial: 2,',
          ),
        ),
        findsOneWidget,
      );
      handle.dispose();
    });

    testWidgets('the summary steps one day at a time', (tester) async {
      // March 18 is today, so there is a day before and none after.
      await pumpHeatmap(tester, selectedDay: march(18), previousDay: march(17));

      final semantics = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(HabitHeatmap),
              matching: find.byType(Semantics),
            ),
          )
          .singleWhere(
            (widget) => widget.properties.customSemanticsActions != null,
          );
      final actions = semantics.properties.customSemanticsActions!;
      expect(actions.keys.map((a) => a.label), ['Previous day']);

      actions.values.single();
      expect(picked, [march(17)]);
    });

    testWidgets('both steps are offered in the middle of the grid', (
      tester,
    ) async {
      await pumpHeatmap(
        tester,
        selectedDay: march(12),
        previousDay: march(11),
        nextDay: march(13),
      );

      final semantics = tester
          .widgetList<Semantics>(
            find.descendant(
              of: find.byType(HabitHeatmap),
              matching: find.byType(Semantics),
            ),
          )
          .singleWhere(
            (widget) => widget.properties.customSemanticsActions != null,
          );
      final actions = semantics.properties.customSemanticsActions!;
      expect(actions.keys.map((a) => a.label), ['Previous day', 'Next day']);

      // The actions report the day they step to.
      for (final action in actions.values) {
        action();
      }
      expect(picked, [march(11), march(13)]);
    });
  });

  group('entrance', () {
    testWidgets('the grid paints in its own layer and still updates', (
      tester,
    ) async {
      await pumpHeatmap(tester);

      expect(
        find.descendant(
          of: find.byType(HabitHeatmap),
          matching: find.byType(RepaintBoundary),
        ),
        findsOneWidget,
      );

      // March 14 is missed at first; completing it repaints the cell.
      expect(fillOf(tester, march(14)), AppColors.light.heatEmpty);
      await pumpHeatmap(
        tester,
        data: const GetHabitHistory()(
          habit: Habit(
            id: 'h1',
            name: 'Drink water',
            iconKey: 'water',
            color: HabitColor.orange,
            dailyTarget: 8,
            schedule: HabitSchedule(
              Weekday.values.toSet()..remove(Weekday.friday),
            ),
            createdAt: DateTime(2026, 3, 1, 12),
          ),
          completions: [
            for (final day in [1, 2, 3, 4, 5, 7, 8, 12, 14])
              Completion(habitId: 'h1', day: march(day), count: 8, target: 8),
            Completion(habitId: 'h1', day: march(10), count: 3, target: 8),
            Completion(habitId: 'h1', day: march(11), count: 4, target: 8),
          ],
          today: march(18),
          firstDay: Weekday.saturday,
        ),
      );
      await tester.pump();

      expect(fillOf(tester, march(14)), AppColors.light.heatFull);
    });

    double gridOpacity(WidgetTester tester) {
      final fade = tester.widget<Opacity>(
        find
            .descendant(
              of: find.byType(HabitHeatmap),
              matching: find.byType(Opacity),
            )
            .first,
      );
      return fade.opacity;
    }

    testWidgets('the grid fades in once when it first appears', (tester) async {
      await pumpHeatmap(tester);
      await tester.pump(const Duration(milliseconds: 150));

      // Halfway through the 300ms fade the grid is still translucent.
      expect(gridOpacity(tester), greaterThan(0));
      expect(gridOpacity(tester), lessThan(1));

      await tester.pumpAndSettle();
      expect(gridOpacity(tester), 1);
    });

    testWidgets('with Reduce Motion there is no fade at all', (tester) async {
      await pumpApp(
        tester,
        disableAnimations: true,
        home: Scaffold(
          body: HabitHeatmap(
            history: history(),
            selectedDay: null,
            onSelectDay: picked.add,
          ),
        ),
      );
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(HabitHeatmap),
          matching: find.byType(Opacity),
        ),
        findsNothing,
      );
    });
  });

  group('legend', () {
    Future<void> pumpLegend(WidgetTester tester, {required bool showPartial}) =>
        pumpApp(
          tester,
          home: Scaffold(body: HabitHeatmapLegend(showPartial: showPartial)),
        );

    testWidgets('names partial days when asked to', (tester) async {
      await pumpLegend(tester, showPartial: true);

      expect(find.text('Partial'), findsOneWidget);
    });

    testWidgets('leaves them out for a goal of 1', (tester) async {
      await pumpLegend(tester, showPartial: false);

      expect(find.text('Partial'), findsNothing);
      expect(find.text('Freeze'), findsOneWidget);
    });
  });
}

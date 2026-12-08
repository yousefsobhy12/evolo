import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/core/widgets/circle_icon_button.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/streak_status.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:evolo/features/habits/presentation/pages/habit_details_page.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/pump_app.dart';

class MockHabitDetailsCubit extends MockCubit<HabitDetailsState>
    implements HabitDetailsCubit;

void main() {
  // 2026-03-18 is a Wednesday. Its week starts on Saturday the 14th.
  CalendarDay march(int day) => CalendarDay(2026, 3, day);

  Habit habitWith({
    String name = 'Drink water',
    int target = 8,
    DateTime? createdAt,
  }) => Habit(
    id: 'h1',
    name: name,
    iconKey: 'water',
    color: HabitColor.orange,
    dailyTarget: target,
    schedule: HabitSchedule(Weekday.values.toSet()..remove(Weekday.friday)),
    createdAt: createdAt ?? DateTime(2026, 3, 1, 12),
  );

  Completion done(CalendarDay day, {int count = 8, int target = 8}) =>
      Completion(habitId: 'h1', day: day, count: count, target: target);

  // The days of the heatmap test: 1-5, 7, 8 complete (which earns a freeze),
  // the 9th spends it, the 10th and 11th are partial, the 12th is complete,
  // the 13th is a Friday, and from the 14th nothing is done.
  final completions = [
    for (final day in [1, 2, 3, 4, 5, 7, 8, 12]) done(march(day)),
    done(march(10), count: 3),
    done(march(11), count: 4),
  ];

  const streak = StreakStatus(
    current: 5,
    longest: 21,
    freezesAvailable: 2,
    frozenDays: [],
    isTodayAtRisk: false,
  );

  /// A success state with real grid days. The streak is set apart, so each of
  /// its three numbers is one that appears nowhere else.
  HabitDetailsState loaded({
    Habit? habit,
    List<Completion>? data,
    CalendarDay? pickedDay,
  }) {
    final shown = habit ?? habitWith();
    final history = const GetHabitHistory()(
      habit: shown,
      completions: data ?? completions,
      today: march(18),
      firstDay: Weekday.saturday,
    );
    return HabitDetailsState(
      status: HabitDetailsStatus.success,
      habit: shown,
      history: HabitHistory(weeks: history.weeks, streak: streak),
      pickedDay: pickedDay,
    );
  }

  const failed = HabitDetailsState(
    status: HabitDetailsStatus.failure,
    failure: DatabaseFailure(),
  );
  const notFound = HabitDetailsState(status: HabitDetailsStatus.notFound);

  late MockHabitDetailsCubit cubit;

  setUpAll(initializeTestLocales);

  setUp(() {
    cubit = MockHabitDetailsCubit();
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  /// Pushed over a stub home, like it is in the app. With [openDirectly] there
  /// is nothing under it.
  Future<GoRouter> pump(
    WidgetTester tester,
    HabitDetailsState state, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    bool openDirectly = false,
    Stream<HabitDetailsState> changes = const Stream.empty(),
  }) async {
    whenListen(cubit, changes, initialState: state);
    Widget stub(String text) => Scaffold(body: Text(text));
    final router = GoRouter(
      initialLocation: openDirectly ? '/details' : AppRoutes.today,
      routes: [
        GoRoute(path: AppRoutes.today, builder: (_, _) => stub('home')),
        GoRoute(
          path: '/details',
          builder: (_, _) => BlocProvider<HabitDetailsCubit>.value(
            value: cubit,
            child: const HabitDetailsPage(),
          ),
        ),
        GoRoute(
          path: AppRoutes.editHabitPattern,
          builder: (_, state) => stub('edit ${state.pathParameters['id']}'),
        ),
      ],
    );
    addTearDown(router.dispose);
    await pumpApp(
      tester,
      router: router,
      locale: locale,
      brightness: brightness,
      textScale: textScale,
    );
    if (!openDirectly) router.push<void>('/details').ignore();
    // Not pumpAndSettle: the shimmer never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    return router;
  }

  Finder backButton() => find.byIcon(Icons.arrow_back);
  Finder editButton() => find.byIcon(Icons.edit_outlined);

  group('states', () {
    testWidgets('loading shows a skeleton and the back button only', (
      tester,
    ) async {
      await pump(tester, const HabitDetailsState());

      expect(find.byType(LoadingSkeleton), findsOneWidget);
      // The identity row (icon, name, schedule), the streak card, and the
      // history heading and grid.
      expect(find.byType(SkeletonBox), findsNWidgets(6));
      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(backButton(), findsOneWidget);
      expect(editButton(), findsNothing);
    });

    testWidgets(
      'loading skeleton is overflow-free in Arabic, dark, large text',
      (tester) async {
        await pump(
          tester,
          const HabitDetailsState(),
          locale: const Locale('ar'),
          brightness: Brightness.dark,
          textScale: 1.5,
        );

        expect(find.byType(LoadingSkeleton), findsOneWidget);
        expect(find.byType(CircularProgressIndicator), findsNothing);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('failure can be retried', (tester) async {
      await pump(tester, failed);
      expect(editButton(), findsNothing);

      await tester.tap(find.text('Try again'));

      verify(() => cubit.retry()).called(1);
    });

    testWidgets(
      'the loaded page is overflow-free in Arabic, dark, large text',
      (tester) async {
        await pump(
          tester,
          loaded(),
          locale: const Locale('ar'),
          brightness: Brightness.dark,
          textScale: 1.5,
        );

        expect(find.byType(HabitHeatmap), findsOneWidget);
        expect(tester.takeException(), isNull);
      },
    );

    testWidgets('content starts at the top, buttons are 48', (tester) async {
      await pump(tester, loaded());

      // The identity row sits right under the top bar, not centred in
      // the page (the state fade used to centre it).
      expect(tester.getTopLeft(find.text('Drink water')).dy, lessThan(120));
      for (final button in tester.widgetList<CircleIconButton>(
        find.byType(CircleIconButton),
      )) {
        expect(button.size, CircleIconButton.minSize);
      }
      expect(
        tester.getSize(find.byType(CircleIconButton).first),
        const Size.square(48),
      );
    });

    testWidgets('a missing habit offers to go back', (tester) async {
      await pump(tester, notFound);
      expect(find.text('This habit is gone'), findsOneWidget);
      expect(editButton(), findsNothing);

      await tester.tap(find.text('Go back'));
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
    });
  });

  group('leaving and editing', () {
    testWidgets('back returns to the page below', (tester) async {
      await pump(tester, loaded());

      await tester.tap(backButton());
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('back goes home when there is nothing below', (tester) async {
      await pump(tester, loaded(), openDirectly: true);

      await tester.tap(backButton());
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('edit opens the form of this habit', (tester) async {
      await pump(tester, loaded());

      await tester.tap(editButton());
      await tester.pumpAndSettle();

      expect(find.text('edit h1'), findsOneWidget);
    });

    testWidgets('checks the date again when the edit page closes', (
      tester,
    ) async {
      final router = await pump(tester, loaded());
      await tester.tap(editButton());
      await tester.pumpAndSettle();
      verifyNever(() => cubit.refreshToday());

      router.pop();
      await tester.pumpAndSettle();

      verify(() => cubit.refreshToday()).called(1);
    });

    testWidgets('checks the date again when the app resumes', (tester) async {
      await pump(tester, loaded());

      tester.binding
        ..handleAppLifecycleStateChanged(AppLifecycleState.inactive)
        ..handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();

      verify(() => cubit.refreshToday()).called(1);
    });
  });

  group('when the habit is deleted', () {
    late StreamController<HabitDetailsState> changes;

    setUp(() => changes = StreamController<HabitDetailsState>());
    // Not awaited: its last event belongs to the test's fake clock, which
    // has stopped by now.
    tearDown(() => unawaited(changes.close()));

    testWidgets('closes only itself, after the edit page above it', (
      tester,
    ) async {
      final router = await pump(tester, loaded(), changes: changes.stream);
      await tester.tap(editButton());
      await tester.pumpAndSettle();

      // The database reports it while the form is still on top.
      changes.add(notFound);
      await tester.pumpAndSettle();
      expect(find.text('edit h1'), findsOneWidget);

      // Then the form closes itself.
      router.pop();
      await tester.pump();
      expect(find.text('This habit is gone'), findsNothing);
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('closes when the report comes after the edit page left', (
      tester,
    ) async {
      final router = await pump(tester, loaded(), changes: changes.stream);
      await tester.tap(editButton());
      await tester.pumpAndSettle();
      router.pop();
      await tester.pumpAndSettle();

      changes.add(notFound);
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('goes home when there is nothing below', (tester) async {
      await pump(tester, loaded(), openDirectly: true, changes: changes.stream);

      changes.add(notFound);
      await tester.pumpAndSettle();

      expect(find.text('home'), findsOneWidget);
    });

    testWidgets('an address with no habit stays and says so', (tester) async {
      await pump(tester, const HabitDetailsState(), changes: changes.stream);

      changes.add(notFound);
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));

      expect(find.text('This habit is gone'), findsOneWidget);
      expect(find.text('home'), findsNothing);
    });
  });

  group('content', () {
    testWidgets('shows what the habit is', (tester) async {
      await pump(tester, loaded());

      expect(find.text('Drink water'), findsOneWidget);
      expect(find.text('Sat, Sun, Mon, Tue, Wed, Thu'), findsOneWidget);
      expect(find.text('8 times a day'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.byType(HabitHeatmap), findsOneWidget);
    });

    testWidgets('shows the three streak numbers', (tester) async {
      await pump(tester, loaded());

      expect(find.text('Current streak'), findsOneWidget);
      expect(find.text('5'), findsOneWidget);
      expect(find.text('Longest streak'), findsOneWidget);
      expect(find.text('21'), findsOneWidget);
      expect(find.text('Freezes'), findsOneWidget);
      expect(find.text('2'), findsOneWidget);
      expect(find.text('available'), findsOneWidget);
    });

    testWidgets('a habit with a goal of 1 has no Partial in its legend', (
      tester,
    ) async {
      await pump(
        tester,
        loaded(
          habit: habitWith(target: 1),
          data: [done(march(17), count: 1, target: 1)],
        ),
      );

      expect(find.text('Partial'), findsNothing);
      expect(find.text('Completed'), findsOneWidget);
    });

    testWidgets('keeps Partial when older days still have it', (tester) async {
      // The goal is 1 now, but March 10 was recorded as 3 of 8.
      await pump(
        tester,
        loaded(habit: habitWith(target: 1), data: [done(march(10), count: 3)]),
      );

      expect(find.text('Partial'), findsOneWidget);
    });

    testWidgets('says when there is no history yet', (tester) async {
      await pump(
        tester,
        loaded(
          habit: habitWith(createdAt: DateTime(2026, 3, 18, 9)),
          data: const [],
        ),
      );

      expect(
        find.text('No history yet. Your completed days will show up here.'),
        findsOneWidget,
      );
    });

    testWidgets('drops that line once there is history', (tester) async {
      await pump(tester, loaded());

      expect(find.textContaining('No history yet'), findsNothing);
    });
  });

  group('the selected day', () {
    testWidgets('is today until another day is picked', (tester) async {
      await pump(tester, loaded());

      expect(find.text('Today · Wednesday, March 18'), findsOneWidget);
      expect(find.text('Not done yet'), findsOneWidget);
    });

    testWidgets('today shows what is done so far', (tester) async {
      await pump(
        tester,
        loaded(data: [...completions, done(march(18), count: 3)]),
      );

      expect(find.text('Partial · 3 of 8 done'), findsOneWidget);
    });

    for (final (day, date, text) in const [
      (12, 'Thursday, March 12', 'Completed · 8 of 8 done'),
      (11, 'Wednesday, March 11', 'Partial · 4 of 8 done'),
      (9, 'Monday, March 9', 'Freeze'),
      (14, 'Saturday, March 14', 'Missed'),
      (13, 'Friday, March 13', 'Rest day'),
    ]) {
      testWidgets('March $day reads "$text"', (tester) async {
        await pump(tester, loaded(pickedDay: march(day)));

        expect(find.text(date), findsOneWidget);
        // The legend says "Freeze", "Missed" and "Rest day" too.
        expect(
          find.text(text),
          text.contains('·') ? findsOneWidget : findsNWidgets(2),
        );
      });
    }

    testWidgets('a covered day with something done says both', (tester) async {
      await pump(
        tester,
        loaded(
          data: [...completions, done(march(9), count: 2)],
          pickedDay: march(9),
        ),
      );

      expect(
        find.text('Partial · 2 of 8 done · Streak saved by a freeze'),
        findsOneWidget,
      );
    });

    testWidgets('a completed goal of 1 has no numbers', (tester) async {
      await pump(
        tester,
        loaded(
          habit: habitWith(target: 1),
          data: [done(march(17), count: 1, target: 1)],
          pickedDay: march(17),
        ),
      );

      expect(find.textContaining('of 1'), findsNothing);
      // Once in the legend, once under the grid.
      expect(find.text('Completed'), findsNWidgets(2));
    });

    testWidgets('shows the year for a day of another year', (tester) async {
      await pump(
        tester,
        loaded(
          habit: habitWith(createdAt: DateTime(2025, 11, 1, 12)),
          pickedDay: CalendarDay(2025, 12, 1),
        ),
      );

      expect(find.text('Monday, December 1, 2025'), findsOneWidget);
    });

    testWidgets('pressing a cell asks the cubit to select it', (tester) async {
      await pump(tester, loaded());
      final cell = find.byKey(HabitHeatmap.cellKey(march(14)));
      await tester.ensureVisible(cell);
      await tester.pump();

      await tester.tap(cell);

      verify(() => cubit.selectDay(march(14))).called(1);
    });
  });

  group('looks', () {
    testWidgets('speaks Arabic', (tester) async {
      await pump(tester, loaded(), locale: const Locale('ar'));

      expect(find.text('السلسلة الحالية'), findsOneWidget);
      expect(find.text('أطول سلسلة'), findsOneWidget);
      expect(find.text('التجميدات'), findsOneWidget);
      expect(find.text('السجل'), findsOneWidget);
      expect(find.text('لم يتم بعد'), findsOneWidget);
    });

    testWidgets('back is at the start side in both directions', (tester) async {
      await pump(tester, loaded(), locale: const Locale('ar'));

      expect(
        tester.getCenter(backButton()).dx,
        greaterThan(tester.getCenter(editButton()).dx),
      );
    });

    for (final (name, state) in [
      (
        'success',
        loaded(habit: habitWith(name: 'اشرب ماء كثيرًا كل يوم ' * 2)),
      ),
      ('no history', loaded(data: const [])),
      ('failure', failed),
      ('not found', notFound),
    ]) {
      testWidgets('no overflow: $name, Arabic, Dark, big font', (tester) async {
        await pump(
          tester,
          state,
          locale: const Locale('ar'),
          brightness: Brightness.dark,
          textScale: 2,
        );

        expect(tester.takeException(), isNull);
      });
    }
  });
}

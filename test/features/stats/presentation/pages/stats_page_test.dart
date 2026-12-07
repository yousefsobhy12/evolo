import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/stats/domain/entities/completion_rate.dart';
import 'package:evolo/features/stats/domain/entities/habit_stats.dart';
import 'package:evolo/features/stats/domain/entities/stats_period.dart';
import 'package:evolo/features/stats/domain/entities/stats_report.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_cubit.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_state.dart';
import 'package:evolo/features/stats/presentation/pages/stats_page.dart';
import 'package:evolo/features/stats/presentation/widgets/habit_bars.dart';
import 'package:evolo/features/stats/presentation/widgets/stats_period_toggle.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/pump_app.dart';

class MockStatsCubit extends MockCubit<StatsState> implements StatsCubit;

void main() {
  HabitStats statsOf(String name, int completed, int due) => HabitStats(
    habit: Habit(
      id: name,
      name: name,
      iconKey: 'book',
      color: HabitColor.green,
      dailyTarget: 1,
      schedule: HabitSchedule.everyDay(),
      createdAt: DateTime(2026, 3, 1, 9),
    ),
    rate: CompletionRate(completedDays: completed, dueDays: due),
    checkIns: completed,
  );

  StatsReport reportOf(List<HabitStats> habits, {int bestStreak = 0}) =>
      StatsReport(
        period: StatsPeriod.week,
        start: CalendarDay(2026, 3, 14),
        end: CalendarDay(2026, 3, 18),
        habits: habits,
        bestStreak: bestStreak,
      );

  // Water: 3 of 4 days. Walk: no counted day. Total: 75%.
  final loaded = StatsState(
    status: StatsStatus.success,
    report: reportOf([
      statsOf('Water', 3, 4),
      statsOf('Walk', 0, 0),
    ], bestStreak: 30),
  );
  final empty = StatsState(
    status: StatsStatus.success,
    report: reportOf(const []),
  );
  const failed = StatsState(
    status: StatsStatus.failure,
    failure: DatabaseFailure(),
  );

  late MockStatsCubit cubit;
  // False while the tab of the statistics is hidden, as the shell does it.
  late ValueNotifier<bool> shown;

  setUpAll(initializeTestLocales);

  setUp(() {
    cubit = MockStatsCubit();
    shown = ValueNotifier(true);
    when(() => cubit.retry()).thenAnswer((_) async {});
  });

  /// Pushed over a stub home, like any route.
  Future<void> pump(
    WidgetTester tester,
    StatsState state, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    whenListen(cubit, const Stream<StatsState>.empty(), initialState: state);
    Widget stub(String text) => Scaffold(body: Text(text));
    final router = GoRouter(
      routes: [
        GoRoute(path: AppRoutes.today, builder: (_, _) => stub('home')),
        GoRoute(
          path: AppRoutes.stats,
          builder: (_, _) => ValueListenableBuilder<bool>(
            valueListenable: shown,
            builder: (_, enabled, child) =>
                TickerMode(enabled: enabled, child: child!),
            child: BlocProvider<StatsCubit>.value(
              value: cubit,
              child: const StatsPage(),
            ),
          ),
        ),
        GoRoute(path: AppRoutes.newHabit, builder: (_, _) => stub('new')),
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
    router.push<void>(AppRoutes.stats).ignore();
    // Not pumpAndSettle: the shimmer never settles.
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  group('the four states', () {
    testWidgets('loading shows the title, the toggle and a skeleton', (
      tester,
    ) async {
      await pump(tester, const StatsState());

      expect(find.text('Statistics'), findsOneWidget);
      expect(find.byType(StatsPeriodToggle), findsOneWidget);
      expect(find.byType(LoadingSkeleton), findsOneWidget);
      // The summary card, the heading, and three bar rows of three boxes.
      expect(find.byType(SkeletonBox), findsNWidgets(11));
      expect(find.byType(CircularProgressIndicator), findsNothing);
    });

    testWidgets(
      'loading skeleton is overflow-free in Arabic, dark, large text',
      (tester) async {
        await pump(
          tester,
          const StatsState(),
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

      await tester.tap(find.text('Try again'));

      verify(() => cubit.retry()).called(1);
    });

    testWidgets('no habits offers to add one and hides the toggle', (
      tester,
    ) async {
      await pump(tester, empty);
      expect(find.byType(StatsPeriodToggle), findsNothing);

      await tester.tap(find.text('Add a habit'));
      await tester.pumpAndSettle();

      expect(find.text('new'), findsOneWidget);
    });

    testWidgets('data shows the summary and one bar per habit', (tester) async {
      await pump(tester, loaded);

      // Once in the summary, once on the bar of the only counted habit.
      expect(find.text('75%'), findsNWidgets(2));
      expect(find.text('30'), findsOneWidget);
      expect(find.text('By habit'), findsOneWidget);
      expect(find.byType(HabitBars), findsOneWidget);
      expect(find.text('Water'), findsOneWidget);
      expect(find.text('Walk'), findsOneWidget);
      expect(find.text('—'), findsOneWidget);
    });
  });

  testWidgets('the toggle shows the period of the state', (tester) async {
    await pump(tester, const StatsState(period: StatsPeriod.month));

    final toggle = tester.widget<StatsPeriodToggle>(
      find.byType(StatsPeriodToggle),
    );
    expect(toggle.period, StatsPeriod.month);
  });

  testWidgets('picking the month goes to the cubit', (tester) async {
    await pump(tester, loaded);

    await tester.tap(find.text('This month'));
    await tester.pump();

    verify(() => cubit.selectPeriod(StatsPeriod.month)).called(1);
  });

  testWidgets('returning to the app refreshes today', (tester) async {
    await pump(tester, loaded);

    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();

    verify(() => cubit.refreshToday()).called(1);
  });

  testWidgets('coming back to the tab refreshes today', (tester) async {
    await pump(tester, loaded);
    shown.value = false;
    await tester.pump();
    verifyNever(() => cubit.refreshToday());

    shown.value = true;
    await tester.pump();
    await tester.pump();

    verify(() => cubit.refreshToday()).called(1);
  });

  testWidgets('has no close button: it is a tab', (tester) async {
    await pump(tester, loaded);

    expect(find.byIcon(Icons.close), findsNothing);
  });

  group('fits a 360 wide phone without overflow', () {
    final states = {'data': loaded, 'empty': empty, 'failure': failed};
    for (final MapEntry(key: name, value: state) in states.entries) {
      for (final (locale, brightness, scale) in [
        (const Locale('en'), Brightness.light, 1.0),
        (const Locale('ar'), Brightness.dark, 1.5),
      ]) {
        testWidgets('$name ${locale.languageCode} x$scale', (tester) async {
          await pump(
            tester,
            state,
            locale: locale,
            brightness: brightness,
            textScale: scale,
          );
          expect(tester.takeException(), isNull);

          await tester.drag(
            find.byType(CustomScrollView),
            const Offset(0, -2000),
          );
          await tester.pump(const Duration(seconds: 1));

          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

/// Renders the README screenshots from the real screens with sample data.
///
/// Skipped in a normal test run. Regenerate with:
///
///     flutter test test/screenshots/generate_screenshots_test.dart \
///       --update-goldens --dart-define=GENERATE_SCREENSHOTS=true
///
/// The images land in `docs/screenshots/`. They are rendered headless at
/// 390x844 with the bundled fonts, so they show the real layout and type
/// without needing an emulator; they are not a substitute for looking at
/// the app on a device.
library;

import 'dart:io';

import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/core/widgets/app_nav_bar.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/entities/streak_status.dart';
import 'package:evolo/features/habits/domain/entities/today_item.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_state.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:evolo/features/habits/presentation/cubit/today_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/today_state.dart';
import 'package:evolo/features/habits/presentation/pages/all_habits_page.dart';
import 'package:evolo/features/habits/presentation/pages/habit_details_page.dart';
import 'package:evolo/features/habits/presentation/pages/today_page.dart';
import 'package:evolo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/presentation/pages/profile_page.dart';
import 'package:evolo/features/stats/domain/entities/completion_rate.dart';
import 'package:evolo/features/stats/domain/entities/habit_stats.dart';
import 'package:evolo/features/stats/domain/entities/stats_period.dart';
import 'package:evolo/features/stats/domain/entities/stats_report.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_cubit.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_state.dart';
import 'package:evolo/features/stats/presentation/pages/stats_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../helpers/fake_preferences_repository.dart';
import '../helpers/mock_export_cubit.dart';
import '../helpers/pump_app.dart';

class _MockTodayCubit extends MockCubit<TodayState> implements TodayCubit;

class _MockAllHabitsCubit extends MockCubit<AllHabitsState>
    implements AllHabitsCubit;

class _MockStatsCubit extends MockCubit<StatsState> implements StatsCubit;

class _MockHabitDetailsCubit extends MockCubit<HabitDetailsState>
    implements HabitDetailsCubit;

const _generate = bool.fromEnvironment('GENERATE_SCREENSHOTS');

/// Sample habits, named per language so the Arabic shots read naturally.
class _Sample {
  const new(this.arabic);

  final bool arabic;

  String get water => arabic ? 'شرب الماء' : 'Drink water';
  String get read => arabic ? 'القراءة' : 'Read';
  String get stretch => arabic ? 'تمارين الإطالة' : 'Stretching';
  String get walk => arabic ? 'المشي الصباحي' : 'Morning walk';
  String get name => arabic ? 'يوسف' : 'Yousef';

  Habit habit(
    String id,
    String habitName, {
    required String iconKey,
    required HabitColor color,
    int target = 1,
    Set<Weekday>? days,
    ReminderTime? reminderTime,
  }) => Habit(
    id: id,
    name: habitName,
    iconKey: iconKey,
    color: color,
    dailyTarget: target,
    schedule: days == null ? HabitSchedule.everyDay() : HabitSchedule(days),
    createdAt: DateTime(2026, 10, 19, 9),
    reminderTime: reminderTime,
  );

  List<Habit> get habits => [
    habit(
      'h1',
      water,
      iconKey: 'water',
      color: HabitColor.orange,
      target: 8,
      reminderTime: ReminderTime(9, 0),
    ),
    habit('h2', read, iconKey: 'book', color: HabitColor.green),
    habit('h3', stretch, iconKey: 'fitness', color: HabitColor.pink),
    habit(
      'h4',
      walk,
      iconKey: 'walk',
      color: HabitColor.green,
      days: {
        Weekday.sunday,
        Weekday.monday,
        Weekday.tuesday,
        Weekday.wednesday,
        Weekday.thursday,
      },
    ),
  ];

  TodayItem item(
    Habit habit, {
    int count = 0,
    int streak = 0,
    int freezes = 0,
    bool atRisk = false,
  }) => TodayItem(
    habit: habit,
    count: count,
    target: habit.dailyTarget,
    streak: StreakStatus(
      current: streak,
      longest: streak + 9,
      freezesAvailable: freezes,
      frozenDays: const [],
      isTodayAtRisk: atRisk,
    ),
  );
}

Future<void> _loadFonts() async {
  Future<void> load(String family, List<String> files) async {
    final loader = FontLoader(family);
    for (final file in files) {
      final bytes = await File(file).readAsBytes();
      loader.addFont(Future.value(ByteData.sublistView(bytes)));
    }
    await loader.load();
  }

  await load('Outfit', [
    'assets/fonts/Outfit-Regular.ttf',
    'assets/fonts/Outfit-Medium.ttf',
    'assets/fonts/Outfit-SemiBold.ttf',
  ]);
  await load('ReadexPro', [
    'assets/fonts/ReadexPro-Regular.ttf',
    'assets/fonts/ReadexPro-Medium.ttf',
    'assets/fonts/ReadexPro-SemiBold.ttf',
  ]);
  // The icon font ships with the SDK; the asset bundle knows it by name.
  try {
    final data = await rootBundle.load('fonts/MaterialIcons-Regular.otf');
    final loader = FontLoader('MaterialIcons')..addFont(Future.value(data));
    await loader.load();
  } on Exception {
    // Icons render as boxes without it; the run still produces the shots.
  }
}

void main() {
  // Sunday 2026-11-22, the same fixed day the widget tests use.
  final today = CalendarDay(2026, 11, 22);

  setUpAll(() async {
    await initializeTestLocales();
    await _loadFonts();
    const sample = _Sample(false);
    registerFallbackValue(sample.item(sample.habits.first));
  });

  /// Pumps [page] in the real theme at phone size, with the floating tab
  /// bar when [tab] is given, then captures it as [fileName].
  Future<void> shoot(
    WidgetTester tester,
    String fileName, {
    required Widget page,
    required Locale locale,
    required Brightness brightness,
    AppNavTab? tab,
    PreferencesCubit? preferences,
    double scrollBy = 0,
  }) async {
    tester.view
      ..physicalSize = const Size(1170, 2532)
      ..devicePixelRatio = 3
      // A phone status bar, so safe-area content is not clipped.
      ..padding = const FakeViewPadding(top: 141, bottom: 102);
    addTearDown(tester.view.reset);

    Widget stub(String text) => Scaffold(body: Text(text));
    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.today,
          builder: (_, _) => Scaffold(
            extendBody: true,
            body: page,
            bottomNavigationBar: tab == null
                ? null
                : AppNavBar(
                    currentTab: tab,
                    avatarKey: 'preset:03',
                    onTabSelected: (_) {},
                    onAddPressed: () {},
                  ),
          ),
        ),
        GoRoute(path: AppRoutes.allHabits, builder: (_, _) => stub('habits')),
        GoRoute(path: AppRoutes.newHabit, builder: (_, _) => stub('new')),
        GoRoute(
          path: AppRoutes.habitDetailsPattern,
          builder: (_, _) => stub('details'),
        ),
        GoRoute(
          path: AppRoutes.editHabitPattern,
          builder: (_, _) => stub('edit'),
        ),
        GoRoute(path: AppRoutes.onboarding, builder: (_, _) => stub('intro')),
      ],
    );
    addTearDown(router.dispose);

    final app = MaterialApp.router(
      debugShowCheckedModeBanner: false,
      routerConfig: router,
      locale: locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      theme: AppTheme.light(locale),
      darkTheme: AppTheme.dark(locale),
      themeMode: brightness == Brightness.dark
          ? ThemeMode.dark
          : ThemeMode.light,
    );
    await tester.pumpWidget(
      preferences == null
          ? app
          : BlocProvider.value(value: preferences, child: app),
    );
    // Let entry animations finish; no pumpAndSettle, the shimmer and the
    // glass blur never "settle" in the fake-async sense that matters here.
    await tester.pump();
    await tester.pump(const Duration(seconds: 2));
    if (scrollBy != 0) {
      await tester.drag(find.byType(Scrollable).first, Offset(0, -scrollBy));
      await tester.pump(const Duration(seconds: 1));
    }
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('../../docs/screenshots/$fileName'),
    );
  }

  PreferencesCubit preferencesFor(
    Locale locale, {
    Brightness brightness = Brightness.light,
    String? name,
  }) {
    final cubit = PreferencesCubit(
      FakePreferencesRepository(
        UserPreferences(
          language: locale.languageCode == 'ar'
              ? AppLanguage.arabic
              : AppLanguage.english,
          themeMode: brightness == Brightness.dark
              ? AppThemeMode.dark
              : AppThemeMode.light,
          name: name,
          avatarKey: 'preset:03',
          onboardingSeen: true,
        ),
      ),
      deviceLocale: locale,
    );
    addTearDown(cubit.close);
    return cubit;
  }

  Future<void> onboarding(
    WidgetTester tester,
    Locale locale,
    Brightness brightness,
    String fileName,
  ) async {
    final preferences = preferencesFor(locale, brightness: brightness);
    await preferences.load();
    await shoot(
      tester,
      fileName,
      page: const OnboardingPage(),
      locale: locale,
      brightness: brightness,
      preferences: preferences,
    );
  }

  Future<void> todayPage(
    WidgetTester tester,
    Locale locale,
    Brightness brightness,
    String fileName,
  ) async {
    final sample = _Sample(locale.languageCode == 'ar');
    final habits = sample.habits;
    final cubit = _MockTodayCubit();
    when(() => cubit.tapCheck(any())).thenAnswer((_) async {});
    when(() => cubit.decrement(any())).thenAnswer((_) async {});
    whenListen(
      cubit,
      const Stream<TodayState>.empty(),
      initialState: TodayState(
        today: today,
        selectedDay: today,
        weekStart: Weekday.saturday,
        firstSelectableDay: CalendarDay(2026, 10, 19),
        status: TodayStatus.success,
        hasAnyHabit: true,
        items: [
          sample.item(habits[0], count: 5, streak: 21, freezes: 2),
          sample.item(habits[1], count: 1, streak: 12),
          sample.item(habits[2], streak: 6, atRisk: true),
          sample.item(habits[3], count: 1, streak: 30, freezes: 1),
        ],
      ),
    );
    await shoot(
      tester,
      fileName,
      page: BlocProvider<TodayCubit>.value(
        value: cubit,
        child: TodayPage(
          now: () => DateTime(2026, 11, 22, 9),
          userName: sample.name,
        ),
      ),
      locale: locale,
      brightness: brightness,
      tab: AppNavTab.home,
    );
  }

  Future<void> allHabits(
    WidgetTester tester,
    Locale locale,
    Brightness brightness,
    String fileName,
  ) async {
    final sample = _Sample(locale.languageCode == 'ar');
    final cubit = _MockAllHabitsCubit();
    when(cubit.retry).thenAnswer((_) async {});
    whenListen(
      cubit,
      const Stream<AllHabitsState>.empty(),
      initialState: AllHabitsState(
        status: AllHabitsStatus.success,
        habits: sample.habits,
      ),
    );
    await shoot(
      tester,
      fileName,
      page: BlocProvider<AllHabitsCubit>.value(
        value: cubit,
        child: const AllHabitsPage(),
      ),
      locale: locale,
      brightness: brightness,
      tab: AppNavTab.habits,
    );
  }

  Future<void> stats(
    WidgetTester tester,
    Locale locale,
    Brightness brightness,
    String fileName,
  ) async {
    final sample = _Sample(locale.languageCode == 'ar');
    final habits = sample.habits;
    HabitStats statsOf(Habit habit, int completed, int due) => HabitStats(
      habit: habit,
      rate: CompletionRate(completedDays: completed, dueDays: due),
      checkIns: completed * 3,
    );
    final cubit = _MockStatsCubit();
    when(cubit.retry).thenAnswer((_) async {});
    whenListen(
      cubit,
      const Stream<StatsState>.empty(),
      initialState: StatsState(
        status: StatsStatus.success,
        report: StatsReport(
          period: StatsPeriod.week,
          start: CalendarDay(2026, 11, 21),
          end: today,
          bestStreak: 30,
          habits: [
            statsOf(habits[0], 6, 7),
            statsOf(habits[1], 5, 7),
            statsOf(habits[2], 3, 7),
            statsOf(habits[3], 5, 5),
          ],
        ),
      ),
    );
    await shoot(
      tester,
      fileName,
      page: BlocProvider<StatsCubit>.value(
        value: cubit,
        child: const StatsPage(),
      ),
      locale: locale,
      brightness: brightness,
      tab: AppNavTab.stats,
    );
  }

  Future<void> details(
    WidgetTester tester,
    Locale locale,
    Brightness brightness,
    String fileName,
  ) async {
    final sample = _Sample(locale.languageCode == 'ar');
    final habit = sample.habits.first;
    // A believable month: mostly complete, a partial day, a frozen day.
    final completions = <Completion>[
      for (var day = 19; day <= 31; day++)
        if (day != 26)
          Completion(
            habitId: habit.id,
            day: CalendarDay(2026, 10, day),
            count: day == 29 ? 4 : 8,
            target: 8,
          ),
      for (var day = 1; day <= 22; day++)
        if (day != 9 && day != 17)
          Completion(
            habitId: habit.id,
            day: CalendarDay(2026, 11, day),
            count: day == 14 ? 5 : 8,
            target: 8,
          ),
    ];
    final history = const GetHabitHistory()(
      habit: habit,
      completions: completions,
      today: today,
      firstDay: Weekday.saturday,
    );
    final cubit = _MockHabitDetailsCubit();
    when(cubit.retry).thenAnswer((_) async {});
    whenListen(
      cubit,
      const Stream<HabitDetailsState>.empty(),
      initialState: HabitDetailsState(
        status: HabitDetailsStatus.success,
        habit: habit,
        history: HabitHistory(
          weeks: history.weeks,
          streak: const StreakStatus(
            current: 21,
            longest: 30,
            freezesAvailable: 2,
            frozenDays: [],
            isTodayAtRisk: false,
          ),
        ),
      ),
    );
    await shoot(
      tester,
      fileName,
      page: BlocProvider<HabitDetailsCubit>.value(
        value: cubit,
        child: const HabitDetailsPage(),
      ),
      locale: locale,
      brightness: brightness,
    );
  }

  Future<void> profile(
    WidgetTester tester,
    Locale locale,
    Brightness brightness,
    String fileName,
  ) async {
    final sample = _Sample(locale.languageCode == 'ar');
    final preferences = preferencesFor(
      locale,
      brightness: brightness,
      name: sample.name,
    );
    await preferences.load();
    await shoot(
      tester,
      fileName,
      page: BlocProvider<ExportCubit>.value(
        value: mockExportCubit(),
        child: const ProfilePage(),
      ),
      locale: locale,
      brightness: brightness,
      tab: AppNavTab.profile,
      preferences: preferences,
      scrollBy: 130,
    );
  }

  group('screenshots', () {
    const en = Locale('en');
    const ar = Locale('ar');

    testWidgets('onboarding en light', (tester) async {
      await onboarding(tester, en, Brightness.light, 'onboarding-en-light.png');
    });
    testWidgets('onboarding ar light', (tester) async {
      await onboarding(tester, ar, Brightness.light, 'onboarding-ar-light.png');
    });
    testWidgets('today en light', (tester) async {
      await todayPage(tester, en, Brightness.light, 'today-en-light.png');
    });
    testWidgets('today ar light', (tester) async {
      await todayPage(tester, ar, Brightness.light, 'today-ar-light.png');
    });
    testWidgets('today en dark', (tester) async {
      await todayPage(tester, en, Brightness.dark, 'today-en-dark.png');
    });
    testWidgets('all habits en light', (tester) async {
      await allHabits(tester, en, Brightness.light, 'all-habits-en-light.png');
    });
    testWidgets('stats en light', (tester) async {
      await stats(tester, en, Brightness.light, 'stats-en-light.png');
    });
    testWidgets('stats ar dark', (tester) async {
      await stats(tester, ar, Brightness.dark, 'stats-ar-dark.png');
    });
    testWidgets('habit details en light', (tester) async {
      await details(tester, en, Brightness.light, 'habit-details-en-light.png');
    });
    testWidgets('habit details ar dark', (tester) async {
      await details(tester, ar, Brightness.dark, 'habit-details-ar-dark.png');
    });
    testWidgets('profile en light', (tester) async {
      await profile(tester, en, Brightness.light, 'profile-en-light.png');
    });
    testWidgets('profile ar light', (tester) async {
      await profile(tester, ar, Brightness.light, 'profile-ar-light.png');
    });
  }, skip: !_generate);
}

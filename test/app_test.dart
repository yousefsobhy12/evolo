import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/app.dart';
import 'package:evolo/core/di/injection.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/router/route_error_page.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/core/widgets/app_nav_bar.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:evolo/dev/theme_showcase_page.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_state.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_form_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/today_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/today_state.dart';
import 'package:evolo/features/habits/presentation/pages/all_habits_page.dart';
import 'package:evolo/features/habits/presentation/pages/habit_details_page.dart';
import 'package:evolo/features/habits/presentation/pages/habit_form_page.dart';
import 'package:evolo/features/habits/presentation/pages/today_page.dart';
import 'package:evolo/features/habits/presentation/utils/habit_icons.dart';
import 'package:evolo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:evolo/features/reminders/presentation/utils/reminder_texts_builder.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/presentation/pages/profile_page.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_header.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_cubit.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_state.dart';
import 'package:evolo/features/stats/presentation/pages/stats_page.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import 'helpers/fake_preferences_repository.dart';
import 'helpers/fake_reminder_scheduler.dart';
import 'helpers/mock_export_cubit.dart';

class MockTodayCubit extends MockCubit<TodayState> implements TodayCubit;

class MockStatsCubit extends MockCubit<StatsState> implements StatsCubit;

class MockAllHabitsCubit extends MockCubit<AllHabitsState>
    implements AllHabitsCubit;

class MockHabitDetailsCubit extends MockCubit<HabitDetailsState>
    implements HabitDetailsCubit;

class MockReminderPromptCubit extends MockCubit<ReminderPrompt>
    implements ReminderPromptCubit;

class MockHabitRepository extends Mock implements HabitRepository;

class MockCompletionRepository extends Mock implements CompletionRepository;

/// The shell of the app: language, direction, routes, tabs. Each page's own
/// behavior is covered in its test file; here the pages get fake cubits so no
/// real database is opened.
void main() {
  // Every screen cubit the app asked for, in order.
  late List<MockTodayCubit> todayCubits;
  late List<MockStatsCubit> statsCubits;
  // The id of every details screen the app opened, in order.
  late List<String> detailsIds;

  setUpAll(() async {
    await initializeDateFormatting('ar');
    await initializeDateFormatting('en');
  });

  setUp(() async {
    todayCubits = [];
    statsCubits = [];
    detailsIds = [];
    await getIt.reset();
    await configureDependencies();
    // Saving a choice must not open the real database.
    await getIt.unregister<PreferencesRepository>();
    // Seen already, so these tests start on the tabs as before: onboarding
    // has its own tests below.
    getIt.registerLazySingleton<PreferencesRepository>(
      () => FakePreferencesRepository(
        const UserPreferences(onboardingSeen: true),
      ),
    );
    // Same registration as production, but the cubit is a stub that shows the
    // "no habits" state (it has no endless spinner, so pumpAndSettle ends).
    await getIt.unregister<TodayCubit>();
    getIt.registerFactory<TodayCubit>(() {
      final today = CalendarDay.fromDateTime(DateTime.now());
      final cubit = MockTodayCubit();
      whenListen(
        cubit,
        const Stream<TodayState>.empty(),
        initialState: TodayState(
          today: today,
          selectedDay: today,
          weekStart: Weekday.saturday,
          status: TodayStatus.success,
        ),
      );
      todayCubits.add(cubit);
      return cubit;
    });
    // The form must not reach the real database either: in a widget test it
    // never answers and the test hangs. Adding a habit calls nothing on the
    // repository until Save, so a bare mock is enough.
    await getIt.unregister<HabitFormCubit>();
    getIt.registerFactoryParam<HabitFormCubit, String?, void>(
      (habitId, _) => HabitFormCubit(
        MockHabitRepository(),
        habitId: habitId,
        defaultIconKey: HabitIcons.keys.first,
      ),
    );
    // And for the details of a habit. "Not found" has no endless spinner.
    await getIt.unregister<HabitDetailsCubit>();
    getIt.registerFactoryParam<HabitDetailsCubit, String, void>((habitId, _) {
      detailsIds.add(habitId);
      final cubit = MockHabitDetailsCubit();
      whenListen(
        cubit,
        const Stream<HabitDetailsState>.empty(),
        initialState: const HabitDetailsState(
          status: HabitDetailsStatus.notFound,
        ),
      );
      return cubit;
    });
    // Same for the statistics: a stub in a state without an endless spinner.
    await getIt.unregister<StatsCubit>();
    getIt.registerFactory<StatsCubit>(() {
      final cubit = MockStatsCubit();
      whenListen(
        cubit,
        const Stream<StatsState>.empty(),
        initialState: const StatsState(status: StatsStatus.failure),
      );
      statsCubits.add(cubit);
      return cubit;
    });
    // The reminders engine reads the real database and the real notification
    // plugin. Here it gets repositories whose streams never answer and a fake
    // scheduler, so it starts and waits quietly. Its own behavior has its tests.
    await getIt.unregister<ReminderSync>();
    getIt.registerLazySingleton<ReminderSync>(() {
      final habits = MockHabitRepository();
      when(habits.watchHabits).thenAnswer((_) => const Stream.empty());
      final completions = MockCompletionRepository();
      when(completions.watchAll).thenAnswer((_) => const Stream.empty());
      return ReminderSync(
        habits: habits,
        completions: completions,
        scheduler: FakeReminderScheduler(),
        textsFor: reminderTextsFor,
        languageCode: 'ar',
      );
    }, dispose: (sync) => sync.dispose());
    // The reminder card on Today reads the database too.
    await getIt.unregister<ReminderPromptCubit>();
    getIt.registerFactory<ReminderPromptCubit>(() {
      final cubit = MockReminderPromptCubit();
      whenListen(
        cubit,
        const Stream<ReminderPrompt>.empty(),
        initialState: ReminderPrompt.none,
      );
      return cubit;
    });
    // The profile page's export button must not open the file dialog.
    await getIt.unregister<ExportCubit>();
    getIt.registerFactory<ExportCubit>(mockExportCubit);
    await getIt.unregister<AllHabitsCubit>();
    getIt.registerFactory<AllHabitsCubit>(() {
      final cubit = MockAllHabitsCubit();
      whenListen(
        cubit,
        const Stream<AllHabitsState>.empty(),
        initialState: const AllHabitsState(status: AllHabitsStatus.success),
      );
      return cubit;
    });
  });

  tearDown(getIt.reset);

  Future<void> pumpApp(WidgetTester tester) async {
    tester.platformDispatcher.localeTestValue = const Locale('ar');
    addTearDown(tester.platformDispatcher.clearLocaleTestValue);
    // `main` loads the preferences before the first frame; the router reads
    // the loaded value, so these tests do the same before pumping.
    await getIt<PreferencesCubit>().load();
    await tester.pumpWidget(const EvoloApp());
    await tester.pumpAndSettle();
  }

  TextDirection direction(WidgetTester tester) =>
      Directionality.of(tester.element(find.byType(AppNavBar)));

  AppNavTab selectedTab(WidgetTester tester) =>
      tester.widget<AppNavBar>(find.byType(AppNavBar)).currentTab;

  Future<void> openTab(WidgetTester tester, AppNavTab tab) async {
    await tester.tap(find.byKey(ValueKey(tab)));
    await tester.pumpAndSettle();
  }

  /// The form focuses the name field, and its caret blinks forever, so
  /// pumpAndSettle would never end.
  Future<void> pumpTransition(WidgetTester tester) async {
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.pump(const Duration(milliseconds: 500));
  }

  /// What Android sends when the user presses or swipes back.
  Future<void> systemBack(WidgetTester tester) async {
    await tester.binding.defaultBinaryMessenger.handlePlatformMessage(
      SystemChannels.navigation.name,
      SystemChannels.navigation.codec.encodeMethodCall(
        const MethodCall('popRoute'),
      ),
      (_) {},
    );
    await tester.pumpAndSettle();
  }

  testWidgets('starts on Today in Arabic (RTL)', (tester) async {
    await pumpApp(tester);

    expect(find.byType(TodayPage), findsOneWidget);
    expect(selectedTab(tester), AppNavTab.home);
    // The greeting depends on the real clock, so check a fixed text.
    final arabic = lookupAppLocalizations(const Locale('ar'));
    expect(find.text(arabic.emptyNoHabitsTitle), findsOneWidget);
    expect(direction(tester), TextDirection.rtl);
  });

  group('onboarding', () {
    /// A first start: the saved preferences say onboarding is not seen.
    Future<void> firstStart(WidgetTester tester) async {
      (getIt<PreferencesRepository>() as FakePreferencesRepository).stored =
          const UserPreferences();
      await pumpApp(tester);
    }

    testWidgets('a first start opens onboarding over the tabs', (tester) async {
      await firstStart(tester);

      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(find.byType(TodayPage), findsNothing);
      expect(find.byType(AppNavBar), findsNothing);
    });

    testWidgets(
      'Start on the last page marks onboarding seen and opens Today',
      (tester) async {
        await firstStart(tester);

        await tester.tap(find.byKey(OnboardingPage.nextButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(OnboardingPage.nextButtonKey));
        await tester.pumpAndSettle();
        await tester.tap(find.byKey(OnboardingPage.startButtonKey));
        await tester.pumpAndSettle();

        expect(find.byType(TodayPage), findsOneWidget);
        expect(find.byType(OnboardingPage), findsNothing);
        final repository =
            getIt<PreferencesRepository>() as FakePreferencesRepository;
        expect(repository.stored.onboardingSeen, isTrue);
      },
    );

    testWidgets('the language button switches the onboarding language live', (
      tester,
    ) async {
      // The device locale is Arabic, so onboarding starts in Arabic.
      await firstStart(tester);

      expect(find.text('ابنِ عادات تدوم'), findsOneWidget);

      await tester.tap(find.byKey(OnboardingPage.languageButtonKey));
      await tester.pumpAndSettle();

      expect(find.text('Form habits that last'), findsOneWidget);
      expect(
        Directionality.of(tester.element(find.byType(OnboardingPage))),
        TextDirection.ltr,
      );
      final repository =
          getIt<PreferencesRepository>() as FakePreferencesRepository;
      expect(repository.stored.language, AppLanguage.english);
    });

    testWidgets('the theme menu switches the theme live', (tester) async {
      await firstStart(tester);

      // System follows the test platform, which is light.
      expect(
        Theme.of(tester.element(find.byType(OnboardingPage))).brightness,
        Brightness.light,
      );

      // Open the menu and pick Dark: the theme changes at once — no
      // invisible System -> Light step first, which was the bug.
      await tester.tap(find.byKey(OnboardingPage.themeButtonKey));
      await tester.pumpAndSettle();
      expect(find.text('داكن'), findsOneWidget);
      await tester.tap(find.text('داكن'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(OnboardingPage))).brightness,
        Brightness.dark,
      );
      final repository =
          getIt<PreferencesRepository>() as FakePreferencesRepository;
      expect(repository.stored.themeMode, AppThemeMode.dark);

      // Pick System again: back to light on this light platform.
      await tester.tap(find.byKey(OnboardingPage.themeButtonKey));
      await tester.pumpAndSettle();
      await tester.tap(find.text('النظام'));
      await tester.pumpAndSettle();
      expect(
        Theme.of(tester.element(find.byType(OnboardingPage))).brightness,
        Brightness.light,
      );
      expect(repository.stored.themeMode, AppThemeMode.system);
    });
  });

  testWidgets('the language picked on the profile reaches every tab', (
    tester,
  ) async {
    await pumpApp(tester);

    await openTab(tester, AppNavTab.profile);
    await tester.ensureVisible(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await openTab(tester, AppNavTab.home);

    final english = lookupAppLocalizations(const Locale('en'));
    expect(find.text(english.emptyNoHabitsTitle), findsOneWidget);
    expect(direction(tester), TextDirection.ltr);
  });

  testWidgets('the name typed on the profile is in the Today greeting', (
    tester,
  ) async {
    await pumpApp(tester);

    await openTab(tester, AppNavTab.profile);
    await tester.enterText(find.byType(TextField), 'يوسف');
    await tester.pump();
    // A focused field blinks forever, which pumpAndSettle cannot wait for.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();
    await openTab(tester, AppNavTab.home);

    // The greeting depends on the real clock, so only the name is checked.
    expect(find.textContaining('\u2068يوسف\u2069'), findsOneWidget);
  });

  testWidgets('the avatar picked on the profile reaches the tab bar', (
    tester,
  ) async {
    await pumpApp(tester);
    expect(tester.widget<AppNavBar>(find.byType(AppNavBar)).avatarKey, isNull);

    await openTab(tester, AppNavTab.profile);
    await tester.tap(find.byKey(ProfileAvatarHeader.editButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfileAvatarPicker.optionKey('preset:03')));
    await tester.pumpAndSettle();

    expect(
      tester.widget<AppNavBar>(find.byType(AppNavBar)).avatarKey,
      'preset:03',
    );
  });

  testWidgets('opens Theme Showcase and comes back', (tester) async {
    await pumpApp(tester);

    await openTab(tester, AppNavTab.profile);
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Theme showcase'));
    await tester.pumpAndSettle();
    expect(find.byType(ThemeShowcasePage), findsOneWidget);

    getIt<GoRouter>().pop();
    await tester.pumpAndSettle();
    expect(find.byType(ProfilePage), findsOneWidget);
  });

  group('the tabs', () {
    testWidgets('each tab opens its page and is marked', (tester) async {
      await pumpApp(tester);

      await openTab(tester, AppNavTab.habits);
      expect(find.byType(AllHabitsPage), findsOneWidget);
      expect(find.byType(TodayPage), findsNothing);
      expect(selectedTab(tester), AppNavTab.habits);

      await openTab(tester, AppNavTab.stats);
      expect(find.byType(StatsPage), findsOneWidget);
      expect(find.byType(TodayPage), findsNothing);
      expect(selectedTab(tester), AppNavTab.stats);

      await openTab(tester, AppNavTab.profile);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(selectedTab(tester), AppNavTab.profile);

      await openTab(tester, AppNavTab.home);
      expect(find.byType(TodayPage), findsOneWidget);
      expect(selectedTab(tester), AppNavTab.home);
    });

    testWidgets('a tab is built on its first visit and then kept', (
      tester,
    ) async {
      await pumpApp(tester);
      expect(statsCubits, isEmpty);

      for (var i = 0; i < 2; i++) {
        await openTab(tester, AppNavTab.stats);
        await openTab(tester, AppNavTab.home);
      }

      expect(todayCubits, hasLength(1));
      expect(statsCubits, hasLength(1));
    });

    testWidgets('coming back to a tab refreshes its day', (tester) async {
      await pumpApp(tester);
      await openTab(tester, AppNavTab.stats);
      // The first visit is not a return.
      verifyNever(() => statsCubits.single.refreshToday());
      clearInteractions(todayCubits.single);

      await openTab(tester, AppNavTab.home);
      verify(() => todayCubits.single.refreshToday()).called(1);

      await openTab(tester, AppNavTab.stats);
      verify(() => statsCubits.single.refreshToday()).called(1);
    });

    testWidgets('going to All habits opens its tab', (tester) async {
      await pumpApp(tester);

      getIt<GoRouter>().go(AppRoutes.allHabits);
      await tester.pumpAndSettle();

      expect(find.byType(AllHabitsPage), findsOneWidget);
      expect(selectedTab(tester), AppNavTab.habits);
    });

    testWidgets('every tab page is told how tall the bar is', (tester) async {
      await pumpApp(tester);

      for (final (tab, page) in const [
        (AppNavTab.home, TodayPage),
        (AppNavTab.habits, AllHabitsPage),
        (AppNavTab.stats, StatsPage),
        (AppNavTab.profile, ProfilePage),
      ]) {
        await openTab(tester, tab);
        final inside = tester.element(
          find
              .descendant(
                of: find.byType(page),
                matching: find.byType(MaxContentWidth),
              )
              .first,
        );

        expect(
          MediaQuery.paddingOf(inside).bottom,
          tester.getSize(find.byType(AppNavBar)).height,
          reason: tab.name,
        );
      }
    });

    testWidgets('a SnackBar shows above the bottom bar', (tester) async {
      await pumpApp(tester);
      final messenger = ScaffoldMessenger.of(
        tester.element(find.byType(TodayPage)),
      )..showSnackBar(const SnackBar(content: Text('saved')));
      await tester.pumpAndSettle();

      expect(find.byType(SnackBar), findsOneWidget);
      expect(
        tester.getRect(find.byType(SnackBar)).bottom,
        lessThanOrEqualTo(tester.getRect(find.byType(AppNavBar)).top),
      );

      messenger.removeCurrentSnackBar();
      await tester.pumpAndSettle();
    });
  });

  group('the Android back button', () {
    for (final tab in AppNavTab.values.skip(1)) {
      testWidgets('from ${tab.name} returns to Home', (tester) async {
        await pumpApp(tester);
        await openTab(tester, tab);

        await systemBack(tester);

        expect(find.byType(TodayPage), findsOneWidget);
        expect(selectedTab(tester), AppNavTab.home);
      });
    }

    testWidgets('on Home leaves the app', (tester) async {
      final calls = <String>[];
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          calls.add(call.method);
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await pumpApp(tester);
      // After a round trip too, not only on a fresh start.
      await openTab(tester, AppNavTab.stats);
      await openTab(tester, AppNavTab.home);

      await systemBack(tester);

      expect(calls, contains('SystemNavigator.pop'));
    });
  });

  group('pages over the bar', () {
    testWidgets('the add button opens the form over it, and back returns', (
      tester,
    ) async {
      await pumpApp(tester);

      await tester.tap(find.byType(FloatingActionButton));
      await pumpTransition(tester);
      expect(find.byType(HabitFormPage), findsOneWidget);
      expect(find.byType(AppNavBar), findsNothing);

      getIt<GoRouter>().pop();
      await pumpTransition(tester);
      expect(find.byType(TodayPage), findsOneWidget);
      expect(find.byType(AppNavBar), findsOneWidget);
    });

    testWidgets("a habit's address opens its details over the bar", (
      tester,
    ) async {
      await pumpApp(tester);

      unawaited(getIt<GoRouter>().push(AppRoutes.habitDetails('abc')));
      await tester.pumpAndSettle();

      expect(find.byType(HabitDetailsPage), findsOneWidget);
      expect(find.byType(AppNavBar), findsNothing);
      expect(detailsIds, ['abc']);
    });

    testWidgets('the new habit address is not read as an id', (tester) async {
      await pumpApp(tester);

      unawaited(getIt<GoRouter>().push(AppRoutes.newHabit));
      await pumpTransition(tester);

      expect(find.byType(HabitFormPage), findsOneWidget);
      expect(find.byType(HabitDetailsPage), findsNothing);
      expect(detailsIds, isEmpty);
    });

    testWidgets('the add button works from another tab and returns to it', (
      tester,
    ) async {
      await pumpApp(tester);
      await openTab(tester, AppNavTab.profile);

      await tester.tap(find.byType(FloatingActionButton));
      await pumpTransition(tester);
      expect(find.byType(HabitFormPage), findsOneWidget);

      getIt<GoRouter>().pop();
      await pumpTransition(tester);
      expect(find.byType(ProfilePage), findsOneWidget);
      expect(selectedTab(tester), AppNavTab.profile);
    });
  });

  testWidgets('unknown route shows localized error page', (tester) async {
    await pumpApp(tester);

    getIt<GoRouter>().go('/nope');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorPage), findsOneWidget);
    expect(find.text('الصفحة غير موجودة'), findsOneWidget);

    await tester.tap(find.text('العودة للرئيسية'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });

  testWidgets('unknown route shows the error page in English', (tester) async {
    (getIt<PreferencesRepository>() as FakePreferencesRepository).stored =
        const UserPreferences(
          onboardingSeen: true,
          language: AppLanguage.english,
        );
    await pumpApp(tester);

    getIt<GoRouter>().go('/nope');
    await tester.pumpAndSettle();
    expect(find.byType(RouteErrorPage), findsOneWidget);
    expect(find.byType(StateMessage), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text('Go home'), findsOneWidget);

    await tester.tap(find.text('Go home'));
    await tester.pumpAndSettle();
    expect(find.byType(TodayPage), findsOneWidget);
  });
}

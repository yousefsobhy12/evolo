import 'package:evolo/core/di/injection.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/router/route_error_page.dart';
import 'package:evolo/core/router/shell_page.dart';
import 'package:evolo/dev/theme_showcase_page.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_form_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/today_cubit.dart';
import 'package:evolo/features/habits/presentation/pages/all_habits_page.dart';
import 'package:evolo/features/habits/presentation/pages/habit_details_page.dart';
import 'package:evolo/features/habits/presentation/pages/habit_form_page.dart';
import 'package:evolo/features/habits/presentation/pages/today_page.dart';
import 'package:evolo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_permission_cubit.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:evolo/features/reminders/presentation/widgets/today_reminder_card.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/presentation/pages/profile_page.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_cubit.dart';
import 'package:evolo/features/stats/presentation/pages/stats_page.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart' show Brightness, Theme;

/// Where the router sends the user, or null to stay where they are. Pure,
/// so tests can call it without a router.
///
/// The preferences are loaded in `main` before the first frame, so the
/// cubit already holds the saved value when the router first asks. The
/// redirect runs again on every navigation, and finishing onboarding always
/// navigates right after marking it seen, so no refresh listenable is
/// needed: a redirect to onboarding lands on a location that returns null,
/// and a redirect to Today does too, so it cannot loop.
String? onboardingRedirect({required bool seen, required String location}) {
  final onOnboarding = location == AppRoutes.onboarding;
  if (!seen && !onOnboarding) return AppRoutes.onboarding;
  if (seen && onOnboarding) return AppRoutes.today;
  return null;
}

GoRouter createAppRouter() {
  return GoRouter(
    initialLocation: AppRoutes.today,
    debugLogDiagnostics: kDebugMode,
    errorBuilder: (context, state) => const RouteErrorPage(),
    redirect: (context, state) => onboardingRedirect(
      seen: getIt<PreferencesCubit>().state.preferences.onboardingSeen,
      location: state.uri.path,
    ),
    routes: [
      // The tabs. Each one keeps its own pages and state while hidden, and
      // is built on its first visit. The order must match `AppNavTab`.
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) =>
            ShellPage(navigationShell: navigationShell),
        branches: [
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.today,
                builder: (context, state) => MultiBlocProvider(
                  providers: [
                    BlocProvider<TodayCubit>(
                      create: (_) => getIt<TodayCubit>(),
                    ),
                    BlocProvider<ReminderPromptCubit>(
                      create: (_) => getIt<ReminderPromptCubit>(),
                    ),
                  ],
                  // Its cubit (the preferences) lives above the whole app.
                  child:
                      BlocSelector<PreferencesCubit, PreferencesState, String?>(
                        selector: (state) => state.preferences.name,
                        builder: (context, name) => TodayPage(
                          userName: name,
                          reminderCard: const TodayReminderCard(),
                        ),
                      ),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.allHabits,
                builder: (context, state) => BlocProvider(
                  create: (_) => getIt<AllHabitsCubit>(),
                  child: const AllHabitsPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              GoRoute(
                path: AppRoutes.stats,
                builder: (context, state) => BlocProvider(
                  create: (_) => getIt<StatsCubit>(),
                  child: const StatsPage(),
                ),
              ),
            ],
          ),
          StatefulShellBranch(
            routes: [
              // The preferences cubit lives above the whole app. The export
              // button's cubit belongs to this page.
              GoRoute(
                path: AppRoutes.profile,
                builder: (context, state) => BlocProvider(
                  create: (_) => getIt<ExportCubit>(),
                  child: const ProfilePage(),
                ),
              ),
            ],
          ),
        ],
      ),
      // Outside the shell: these cover the bottom bar.
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => const OnboardingPage(),
      ),
      GoRoute(
        path: AppRoutes.newHabit,
        builder: (context, state) => _habitForm(getIt.call),
      ),
      // After `newHabit`: the first match wins, and `:id` would match "new".
      GoRoute(
        path: AppRoutes.habitDetailsPattern,
        builder: (context, state) => BlocProvider(
          create: (_) =>
              getIt<HabitDetailsCubit>(param1: state.pathParameters['id']),
          child: const HabitDetailsPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.editHabitPattern,
        builder: (context, state) => _habitForm(
          () => getIt<HabitFormCubit>(param1: state.pathParameters['id']),
        ),
      ),
      if (kDebugMode)
        GoRoute(
          path: AppRoutes.themeShowcase,
          builder: (context, state) {
            final preferences = context.read<PreferencesCubit>();
            return ThemeShowcasePage(
              onToggleTheme: () => preferences.setThemeMode(
                Theme.of(context).brightness == Brightness.dark
                    ? AppThemeMode.light
                    : AppThemeMode.dark,
              ),
              onToggleLocale: () => preferences.setLanguage(
                preferences.state.language == AppLanguage.arabic
                    ? AppLanguage.english
                    : AppLanguage.arabic,
              ),
            );
          },
        ),
    ],
  );
}

/// The add and edit routes share the providers of the form.
Widget _habitForm(HabitFormCubit Function() createForm) => MultiBlocProvider(
  providers: [
    BlocProvider<HabitFormCubit>(create: (_) => createForm()),
    BlocProvider<ReminderPermissionCubit>(
      create: (_) => getIt<ReminderPermissionCubit>(),
    ),
  ],
  child: const HabitFormPage(),
);

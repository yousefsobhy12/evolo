import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/entitlements/all_unlocked.dart';
import 'package:evolo/core/entitlements/entitlements.dart';
import 'package:evolo/core/preferences/data/preferences_repository_impl.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_router.dart';
import 'package:evolo/features/habits/habits_injection.dart';
import 'package:evolo/features/reminders/reminders_injection.dart';
import 'package:evolo/features/settings/settings_injection.dart';
import 'package:evolo/features/stats/stats_injection.dart';
import 'package:flutter/widgets.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

final GetIt getIt = GetIt.instance;

/// Manual registration (no injectable, see project decisions).
/// Each feature adds its own `registerXxx(getIt)` function in later sessions.
Future<void> configureDependencies() async {
  getIt
    ..registerLazySingleton<AppDatabase>(
      AppDatabase.open,
      dispose: (database) => database.close(),
    )
    ..registerLazySingleton<PreferencesRepository>(
      () => PreferencesRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<PreferencesCubit>(
      () => PreferencesCubit(
        getIt<PreferencesRepository>(),
        deviceLocale: WidgetsBinding.instance.platformDispatcher.locale,
      ),
    )
    // What the user's plan allows. Everyone has everything for now.
    ..registerLazySingleton<Entitlements>(() => const AllUnlocked())
    ..registerLazySingleton<GoRouter>(createAppRouter);

  registerHabitsFeature(getIt);
  registerStatsFeature(getIt);
  registerRemindersFeature(getIt);
  registerSettingsFeature(getIt);
}

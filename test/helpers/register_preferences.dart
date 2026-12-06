import 'dart:ui';

import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/preferences/data/preferences_repository_impl.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:get_it/get_it.dart';

/// What the screen cubits need from the core setup, for the injection tests.
/// Requires [AppDatabase] to be registered first.
void registerPreferences(GetIt getIt) {
  getIt
    ..registerLazySingleton<PreferencesRepository>(
      () => PreferencesRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerLazySingleton<PreferencesCubit>(
      () => PreferencesCubit(
        getIt<PreferencesRepository>(),
        deviceLocale: const Locale('ar'),
      ),
    );
}

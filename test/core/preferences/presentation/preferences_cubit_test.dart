import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../helpers/fake_preferences_repository.dart';

void main() {
  late FakePreferencesRepository repository;

  setUp(() => repository = FakePreferencesRepository());

  PreferencesCubit build({Locale device = const Locale('ar', 'EG')}) =>
      PreferencesCubit(repository, deviceLocale: device);

  test('follows the device language and theme at first', () {
    expect(build().state.locale, const Locale('ar'));
    expect(
      build(device: const Locale('en', 'US')).state.locale,
      const Locale('en'),
    );
    expect(build().state.themeMode, ThemeMode.system);
  });

  test('falls back to Arabic for an unsupported device language', () {
    expect(build(device: const Locale('fr')).state.locale, const Locale('ar'));
  });

  test('keeps the choices for the next start', () async {
    final first = build();
    await first.setLanguage(AppLanguage.english);
    await first.setThemeMode(AppThemeMode.dark);

    final second = build();
    await second.load();

    expect(second.state.locale, const Locale('en'));
    expect(second.state.themeMode, ThemeMode.dark);
  });

  blocTest<PreferencesCubit, PreferencesState>(
    'a failed load keeps the defaults',
    setUp: () => repository.failure = const DatabaseFailure(),
    build: build,
    act: (cubit) => cubit.load(),
    expect: () => <PreferencesState>[],
  );

  blocTest<PreferencesCubit, PreferencesState>(
    'a failed save keeps the choice and reports the failure',
    setUp: () => repository.failure = const DatabaseFailure(),
    build: build,
    act: (cubit) => cubit.setThemeMode(AppThemeMode.dark),
    expect: () => const [
      PreferencesState(
        deviceLanguage: AppLanguage.arabic,
        preferences: UserPreferences(themeMode: AppThemeMode.dark),
      ),
      PreferencesState(
        deviceLanguage: AppLanguage.arabic,
        preferences: UserPreferences(themeMode: AppThemeMode.dark),
        saveFailure: DatabaseFailure(),
      ),
    ],
  );

  blocTest<PreferencesCubit, PreferencesState>(
    'picking the current value does nothing',
    build: build,
    act: (cubit) => cubit.setThemeMode(AppThemeMode.system),
    expect: () => <PreferencesState>[],
    verify: (_) => expect(repository.saves, 0),
  );

  test('picking the device language saves it as a choice', () async {
    await build().setLanguage(AppLanguage.arabic);

    expect(repository.stored.language, AppLanguage.arabic);
  });
}

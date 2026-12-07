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

  group('name', () {
    blocTest<PreferencesCubit, PreferencesState>(
      'is saved trimmed',
      build: build,
      act: (cubit) => cubit.setName('  Joe '),
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(name: 'Joe'),
        ),
      ],
      verify: (_) => expect(repository.stored.name, 'Joe'),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'a blank text removes it',
      setUp: () => repository.stored = const UserPreferences(name: 'Joe'),
      build: build,
      act: (cubit) async {
        await cubit.load();
        await cubit.setName('   ');
      },
      skip: 1,
      expect: () => const [
        PreferencesState(deviceLanguage: AppLanguage.arabic),
      ],
      verify: (_) => expect(repository.stored.name, isNull),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'one that is too long is ignored: no change and no save',
      build: build,
      act: (cubit) => cubit.setName('a' * 31),
      expect: () => <PreferencesState>[],
      verify: (_) => expect(repository.saves, 0),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'the same name again, or only more spaces, does not save again',
      build: build,
      act: (cubit) async {
        await cubit.setName('Joe');
        await cubit.setName('Joe ');
        await cubit.setName(' Joe');
      },
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(name: 'Joe'),
        ),
      ],
      verify: (_) => expect(repository.saves, 1),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'a failed save keeps the name and reports the failure',
      setUp: () => repository.failure = const DatabaseFailure(),
      build: build,
      act: (cubit) => cubit.setName('Joe'),
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(name: 'Joe'),
        ),
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(name: 'Joe'),
          saveFailure: DatabaseFailure(),
        ),
      ],
    );

    test('is there at the next start', () async {
      await build().setName('Joe');

      final next = build();
      await next.load();

      expect(next.state.preferences.name, 'Joe');
    });
  });

  group('avatar key', () {
    blocTest<PreferencesCubit, PreferencesState>(
      'is saved',
      build: build,
      act: (cubit) => cubit.setAvatarKey('preset:03'),
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(avatarKey: 'preset:03'),
        ),
      ],
      verify: (_) => expect(repository.stored.avatarKey, 'preset:03'),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'null removes it',
      setUp: () =>
          repository.stored = const UserPreferences(avatarKey: 'preset:03'),
      build: build,
      act: (cubit) async {
        await cubit.load();
        await cubit.setAvatarKey(null);
      },
      skip: 1,
      expect: () => const [
        PreferencesState(deviceLanguage: AppLanguage.arabic),
      ],
      verify: (_) => expect(repository.stored.avatarKey, isNull),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'the same key again does not save again',
      build: build,
      act: (cubit) async {
        await cubit.setAvatarKey('preset:03');
        await cubit.setAvatarKey('preset:03');
      },
      verify: (_) => expect(repository.saves, 1),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'a failed save keeps the choice and reports the failure',
      setUp: () => repository.failure = const DatabaseFailure(),
      build: build,
      act: (cubit) => cubit.setAvatarKey('preset:03'),
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(avatarKey: 'preset:03'),
        ),
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(avatarKey: 'preset:03'),
          saveFailure: DatabaseFailure(),
        ),
      ],
    );
  });

  group('onboarding seen', () {
    blocTest<PreferencesCubit, PreferencesState>(
      'is saved',
      build: build,
      act: (cubit) => cubit.markOnboardingSeen(),
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(onboardingSeen: true),
        ),
      ],
      verify: (_) => expect(repository.stored.onboardingSeen, isTrue),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'marking it again does not save again',
      build: build,
      act: (cubit) async {
        await cubit.markOnboardingSeen();
        await cubit.markOnboardingSeen();
      },
      verify: (_) => expect(repository.saves, 1),
    );

    blocTest<PreferencesCubit, PreferencesState>(
      'a failed save keeps the choice and reports the failure',
      setUp: () => repository.failure = const DatabaseFailure(),
      build: build,
      act: (cubit) => cubit.markOnboardingSeen(),
      expect: () => const [
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(onboardingSeen: true),
        ),
        PreferencesState(
          deviceLanguage: AppLanguage.arabic,
          preferences: UserPreferences(onboardingSeen: true),
          saveFailure: DatabaseFailure(),
        ),
      ],
    );

    test('is there at the next start', () async {
      await build().markOnboardingSeen();

      final next = build();
      await next.load();

      expect(next.state.preferences.onboardingSeen, isTrue);
    });
  });
}

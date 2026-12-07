import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/data/preferences_repository_impl.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  late AppDatabase database;
  late PreferencesRepositoryImpl repository;

  setUp(() {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(database.close);
    repository = PreferencesRepositoryImpl(database);
  });

  Future<UserPreferences> loaded() async =>
      (await repository.load()).getOrElse((failure) => fail('$failure'));

  test('loads the defaults when nothing is saved', () async {
    expect(await loaded(), const UserPreferences());
  });

  test('loads every saved choice', () async {
    await repository.saveLanguage(AppLanguage.english);
    await repository.saveThemeMode(AppThemeMode.dark);
    await repository.saveDigitStyle(DigitStyle.arabicIndic);
    await repository.saveWeekStart(WeekStart.sunday);
    await repository.saveOnboardingSeen(true);

    expect(
      await loaded(),
      const UserPreferences(
        language: AppLanguage.english,
        themeMode: AppThemeMode.dark,
        digitStyle: DigitStyle.arabicIndic,
        weekStart: WeekStart.sunday,
        onboardingSeen: true,
      ),
    );
  });

  test('saving again replaces the old value', () async {
    await repository.saveThemeMode(AppThemeMode.dark);
    await repository.saveThemeMode(AppThemeMode.light);

    expect((await loaded()).themeMode, AppThemeMode.light);
  });

  test('saving one choice does not write the others', () async {
    await repository.saveThemeMode(AppThemeMode.dark);

    final rows = await database.select(database.appSettings).get();

    expect(rows.map((row) => row.settingKey), [
      PreferencesRepositoryImpl.themeModeKey,
    ]);
  });

  test('an unknown stored value falls back to the default', () async {
    for (final key in [
      PreferencesRepositoryImpl.languageKey,
      PreferencesRepositoryImpl.themeModeKey,
      PreferencesRepositoryImpl.digitStyleKey,
      PreferencesRepositoryImpl.weekStartKey,
      PreferencesRepositoryImpl.onboardingSeenKey,
    ]) {
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(settingKey: key, settingValue: '?'),
          );
    }

    expect(await loaded(), const UserPreferences());
  });

  test('watches the week start, skipping writes to other settings', () async {
    final seen = <WeekStart>[];
    final subscription = repository.watchWeekStart().listen(
      (result) => result.fold((failure) => fail('$failure'), seen.add),
    );
    addTearDown(subscription.cancel);
    Future<void> settle() =>
        Future<void>.delayed(const Duration(milliseconds: 50));

    await settle();
    await repository.saveThemeMode(AppThemeMode.dark);
    await settle();
    await repository.saveWeekStart(WeekStart.monday);
    await settle();

    expect(seen, [WeekStart.saturday, WeekStart.monday]);
  });

  group('name', () {
    Future<List<AppSettingRow>> rows() =>
        database.select(database.appSettings).get();

    test('is saved trimmed and loaded again', () async {
      final result = await repository.saveName('  Joe  ');

      expect(result, const Right<Failure, Unit>(unit));
      expect((await loaded()).name, 'Joe');
    });

    test('is kept with its capitals, inner spaces and any script', () async {
      await repository.saveName('يوسف Sobhy');

      expect((await loaded()).name, 'يوسف Sobhy');
    });

    test('a blank name or null removes it', () async {
      await repository.saveName('Joe');
      await repository.saveName('   ');
      expect((await loaded()).name, isNull);
      expect(await rows(), isEmpty);

      await repository.saveName('Joe');
      await repository.saveName(null);
      expect((await loaded()).name, isNull);
      expect(await rows(), isEmpty);
    });

    test('removing a name that was never saved is not an error', () async {
      expect(await repository.saveName(null), const Right<Failure, Unit>(unit));
    });

    test('a name that is too long is refused and nothing changes', () async {
      await repository.saveName('Joe');

      final result = await repository.saveName('a' * 31);

      expect(
        result,
        const Left<Failure, Unit>(
          ValidationFailure(ValidationReason.nameTooLong),
        ),
      );
      expect((await loaded()).name, 'Joe');
    });

    test('a blank value in the table loads as no name', () async {
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              settingKey: PreferencesRepositoryImpl.nameKey,
              settingValue: '   ',
            ),
          );

      expect((await loaded()).name, isNull);
    });

    test('saving it does not write the other choices', () async {
      await repository.saveName('Joe');

      expect((await rows()).map((row) => row.settingKey), [
        PreferencesRepositoryImpl.nameKey,
      ]);
    });
  });

  group('avatar key', () {
    Future<List<AppSettingRow>> rows() =>
        database.select(database.appSettings).get();

    test('is saved and loaded again', () async {
      final result = await repository.saveAvatarKey('preset:03');

      expect(result, const Right<Failure, Unit>(unit));
      expect((await loaded()).avatarKey, 'preset:03');
    });

    test('a key this version does not know is kept as it is', () async {
      await repository.saveAvatarKey('file:/avatars/me.png');

      expect((await loaded()).avatarKey, 'file:/avatars/me.png');
    });

    test('null or a blank key removes it', () async {
      await repository.saveAvatarKey('preset:03');
      await repository.saveAvatarKey(null);
      expect((await loaded()).avatarKey, isNull);
      expect(await rows(), isEmpty);

      await repository.saveAvatarKey('preset:03');
      await repository.saveAvatarKey('  ');
      expect(await rows(), isEmpty);
    });

    test('does not touch the name', () async {
      await repository.saveName('Joe');
      await repository.saveAvatarKey('preset:03');
      await repository.saveAvatarKey(null);

      expect((await loaded()).name, 'Joe');
    });
  });

  group('onboarding seen', () {
    Future<List<AppSettingRow>> rows() =>
        database.select(database.appSettings).get();

    test('is saved and loaded again', () async {
      final result = await repository.saveOnboardingSeen(true);

      expect(result, const Right<Failure, Unit>(unit));
      expect((await loaded()).onboardingSeen, isTrue);
    });

    test('saving false again clears it', () async {
      await repository.saveOnboardingSeen(true);
      await repository.saveOnboardingSeen(false);

      expect((await loaded()).onboardingSeen, isFalse);
    });

    test('a value that is not true loads as not seen', () async {
      await database
          .into(database.appSettings)
          .insert(
            AppSettingsCompanion.insert(
              settingKey: PreferencesRepositoryImpl.onboardingSeenKey,
              settingValue: 'yes',
            ),
          );

      expect((await loaded()).onboardingSeen, isFalse);
    });

    test('saving it does not write the other choices', () async {
      await repository.saveOnboardingSeen(true);

      expect((await rows()).map((row) => row.settingKey), [
        PreferencesRepositoryImpl.onboardingSeenKey,
      ]);
    });
  });

  test('a database error comes back as a failure', () async {
    await database.customStatement('DROP TABLE app_settings');

    final read = await repository.load();
    final write = await repository.saveWeekStart(WeekStart.monday);
    final writeName = await repository.saveName('Joe');
    final removeName = await repository.saveName(null);
    final avatar = await repository.saveAvatarKey('preset:01');
    final seen = await repository.saveOnboardingSeen(true);

    expect(read, const Left<Failure, UserPreferences>(DatabaseFailure()));
    expect(write, const Left<Failure, Unit>(DatabaseFailure()));
    expect(writeName, const Left<Failure, Unit>(DatabaseFailure()));
    expect(removeName, const Left<Failure, Unit>(DatabaseFailure()));
    expect(avatar, const Left<Failure, Unit>(DatabaseFailure()));
    expect(seen, const Left<Failure, Unit>(DatabaseFailure()));
  });
}

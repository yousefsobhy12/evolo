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

    expect(
      await loaded(),
      const UserPreferences(
        language: AppLanguage.english,
        themeMode: AppThemeMode.dark,
        digitStyle: DigitStyle.arabicIndic,
        weekStart: WeekStart.sunday,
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

  test('a database error comes back as a failure', () async {
    await database.customStatement('DROP TABLE app_settings');

    final read = await repository.load();
    final write = await repository.saveWeekStart(WeekStart.monday);

    expect(read, const Left<Failure, UserPreferences>(DatabaseFailure()));
    expect(write, const Left<Failure, Unit>(DatabaseFailure()));
  });
}

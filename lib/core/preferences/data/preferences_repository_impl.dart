import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/errors/guard.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:fpdart/fpdart.dart';

/// Kept in the app settings table (schema v3), one row per choice.
class PreferencesRepositoryImpl implements PreferencesRepository {
  new(this._database);

  // Stored on the user's phone: never rename these.
  static const String languageKey = 'language';
  static const String themeModeKey = 'theme_mode';
  static const String digitStyleKey = 'digit_style';
  static const String weekStartKey = 'week_start';

  final AppDatabase _database;

  @override
  Future<Either<Failure, UserPreferences>> load() => guard(() async {
    final rows = await _database.select(_database.appSettings).get();
    final stored = {for (final row in rows) row.settingKey: row.settingValue};
    const defaults = UserPreferences();

    return Right(
      UserPreferences(
        language: AppLanguage.values.asNameMap()[stored[languageKey]],
        themeMode:
            AppThemeMode.values.asNameMap()[stored[themeModeKey]] ??
            defaults.themeMode,
        digitStyle:
            DigitStyle.values.asNameMap()[stored[digitStyleKey]] ??
            defaults.digitStyle,
        weekStart:
            WeekStart.values.asNameMap()[stored[weekStartKey]] ??
            defaults.weekStart,
      ),
    );
  });

  @override
  Stream<Either<Failure, WeekStart>> watchWeekStart() {
    final query = _database.select(_database.appSettings)
      ..where((row) => row.settingKey.equals(weekStartKey));
    return query
        .watchSingleOrNull()
        .mapToEither(
          (row) =>
              WeekStart.values.asNameMap()[row?.settingValue] ??
              const UserPreferences().weekStart,
        )
        // Drift runs the query again after any write to the table.
        .distinct();
  }

  @override
  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language) =>
      _write(languageKey, language.name);

  @override
  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode) =>
      _write(themeModeKey, themeMode.name);

  @override
  Future<Either<Failure, Unit>> saveDigitStyle(DigitStyle digitStyle) =>
      _write(digitStyleKey, digitStyle.name);

  @override
  Future<Either<Failure, Unit>> saveWeekStart(WeekStart weekStart) =>
      _write(weekStartKey, weekStart.name);

  Future<Either<Failure, Unit>> _write(String key, String value) =>
      guard(() async {
        await _database
            .into(_database.appSettings)
            .insertOnConflictUpdate(
              AppSettingsCompanion.insert(settingKey: key, settingValue: value),
            );
        return const Right(unit);
      });
}

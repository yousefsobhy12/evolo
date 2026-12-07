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
  static const String nameKey = 'profile_name';
  static const String avatarKeyKey = 'profile_avatar';
  static const String onboardingSeenKey = 'onboarding_seen';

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
        // A blank value in the table is read as no name.
        name: UserPreferences.normalizeName(stored[nameKey] ?? ''),
        avatarKey: UserPreferences.normalizeName(stored[avatarKeyKey] ?? ''),
        // Missing, blank or anything but 'true' means not seen.
        onboardingSeen: stored[onboardingSeenKey] == 'true',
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

  @override
  Future<Either<Failure, Unit>> saveName(String? name) {
    final raw = name ?? '';
    final reason = UserPreferences.validateName(raw);
    if (reason != null) return Future.value(Left(ValidationFailure(reason)));

    final normalized = UserPreferences.normalizeName(raw);
    return normalized == null ? _delete(nameKey) : _write(nameKey, normalized);
  }

  @override
  Future<Either<Failure, Unit>> saveAvatarKey(String? avatarKey) {
    // The same trim-or-nothing rule as the name, without a length limit.
    final normalized = UserPreferences.normalizeName(avatarKey ?? '');
    return normalized == null
        ? _delete(avatarKeyKey)
        : _write(avatarKeyKey, normalized);
  }

  @override
  Future<Either<Failure, Unit>> saveOnboardingSeen(bool seen) =>
      _write(onboardingSeenKey, seen ? 'true' : 'false');

  Future<Either<Failure, Unit>> _delete(String key) => guard(() async {
    final delete = _database.delete(_database.appSettings)
      ..where((row) => row.settingKey.equals(key));
    await delete.go();
    return const Right(unit);
  });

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

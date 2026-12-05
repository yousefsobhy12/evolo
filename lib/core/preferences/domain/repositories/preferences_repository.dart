import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:fpdart/fpdart.dart';

/// Saves and reads the settings. Each choice is saved on its own, so saving
/// one never writes a value the user did not pick.
abstract interface class PreferencesRepository {
  Future<Either<Failure, UserPreferences>> load();

  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language);

  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode);

  Future<Either<Failure, Unit>> saveDigitStyle(DigitStyle digitStyle);

  Future<Either<Failure, Unit>> saveWeekStart(WeekStart weekStart);
}

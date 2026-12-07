import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:fpdart/fpdart.dart';

/// Saves and reads the settings. Each choice is saved on its own, so saving
/// one never writes a value the user did not pick.
abstract interface class PreferencesRepository {
  Future<Either<Failure, UserPreferences>> load();

  /// The saved week start, and again each time it changes. The screens that
  /// are already open follow it.
  Stream<Either<Failure, WeekStart>> watchWeekStart();

  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language);

  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode);

  Future<Either<Failure, Unit>> saveDigitStyle(DigitStyle digitStyle);

  Future<Either<Failure, Unit>> saveWeekStart(WeekStart weekStart);

  /// A null or blank [name] removes the name. One longer than
  /// [UserPreferences.maxNameLength] is a `ValidationFailure` and nothing is
  /// written.
  Future<Either<Failure, Unit>> saveName(String? name);

  /// A null or blank [avatarKey] removes the avatar.
  Future<Either<Failure, Unit>> saveAvatarKey(String? avatarKey);

  /// Whether the user has finished onboarding. False until they do.
  Future<Either<Failure, Unit>> saveOnboardingSeen(bool seen);
}

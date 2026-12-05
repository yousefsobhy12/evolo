import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:fpdart/fpdart.dart';

/// Keeps the preferences in memory. Set [failure] to make every call fail.
class FakePreferencesRepository implements PreferencesRepository {
  new([this.stored = const UserPreferences()]);

  UserPreferences stored;
  Failure? failure;
  int saves = 0;

  @override
  Future<Either<Failure, UserPreferences>> load() async {
    final failure = this.failure;
    return failure == null ? Right(stored) : Left(failure);
  }

  @override
  Future<Either<Failure, Unit>> saveLanguage(AppLanguage language) =>
      _save(stored.copyWith(language: language));

  @override
  Future<Either<Failure, Unit>> saveThemeMode(AppThemeMode themeMode) =>
      _save(stored.copyWith(themeMode: themeMode));

  @override
  Future<Either<Failure, Unit>> saveDigitStyle(DigitStyle digitStyle) =>
      _save(stored.copyWith(digitStyle: digitStyle));

  @override
  Future<Either<Failure, Unit>> saveWeekStart(WeekStart weekStart) =>
      _save(stored.copyWith(weekStart: weekStart));

  Future<Either<Failure, Unit>> _save(UserPreferences next) async {
    saves++;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    stored = next;
    return const Right(unit);
  }
}

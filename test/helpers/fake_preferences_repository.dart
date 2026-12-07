import 'dart:async';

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
  final _weekStarts = StreamController<Either<Failure, WeekStart>>.broadcast();

  @override
  Stream<Either<Failure, WeekStart>> watchWeekStart() =>
      Stream.multi((controller) {
        controller.add(Right(stored.weekStart));
        final subscription = _weekStarts.stream.listen(controller.add);
        controller.onCancel = subscription.cancel;
      });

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
  Future<Either<Failure, Unit>> saveWeekStart(WeekStart weekStart) async {
    final result = await _save(stored.copyWith(weekStart: weekStart));
    if (result.isRight()) _weekStarts.add(Right(weekStart));
    return result;
  }

  @override
  Future<Either<Failure, Unit>> saveName(String? name) =>
      _save(stored.copyWith(name: () => name));

  @override
  Future<Either<Failure, Unit>> saveAvatarKey(String? avatarKey) =>
      _save(stored.copyWith(avatarKey: () => avatarKey));

  @override
  Future<Either<Failure, Unit>> saveOnboardingSeen(bool seen) =>
      _save(stored.copyWith(onboardingSeen: seen));

  Future<Either<Failure, Unit>> _save(UserPreferences next) async {
    saves++;
    final failure = this.failure;
    if (failure != null) return Left(failure);
    stored = next;
    return const Right(unit);
  }
}

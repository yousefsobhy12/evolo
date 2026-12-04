import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/errors/guard.dart';
import 'package:evolo/features/reminders/domain/repositories/reminder_prompt_repository.dart';
import 'package:fpdart/fpdart.dart';

/// Kept in the app settings table (schema v3).
class ReminderPromptRepositoryImpl implements ReminderPromptRepository {
  new(this._database);

  /// Stored on the user's phone: never rename it.
  static const String dismissedKey = 'reminder_card_dismissed';

  final AppDatabase _database;

  @override
  Future<Either<Failure, bool>> isSetUpDismissed() => guard(() async {
    final query = _database.select(_database.appSettings)
      ..where((row) => row.settingKey.equals(dismissedKey));
    return Right(await query.getSingleOrNull() != null);
  });

  @override
  Future<Either<Failure, Unit>> dismissSetUp() => guard(() async {
    await _database
        .into(_database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            settingKey: dismissedKey,
            settingValue: 'true',
          ),
        );
    return const Right(unit);
  });
}

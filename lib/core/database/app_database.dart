import 'package:drift/drift.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:evolo/core/database/app_settings_table.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/data/datasources/calendar_day_converter.dart';
import 'package:evolo/features/habits/data/datasources/completions_dao.dart';
import 'package:evolo/features/habits/data/datasources/completions_table.dart';
import 'package:evolo/features/habits/data/datasources/habit_schedule_converter.dart';
import 'package:evolo/features/habits/data/datasources/habits_dao.dart';
import 'package:evolo/features/habits/data/datasources/habits_table.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:path_provider/path_provider.dart';

part 'app_database.g.dart';

@DriftDatabase(
  tables: [Habits, Completions, AppSettings],
  daos: [HabitsDao, CompletionsDao],
)
class AppDatabase extends _$AppDatabase {
  /// Takes the executor as an argument so tests can pass an in-memory one.
  new(super.e);

  /// The real, on-disk database used by the app.
  factory open() {
    return AppDatabase(
      driftDatabase(
        name: 'evolo',
        native: const DriftNativeOptions(
          databaseDirectory: getApplicationSupportDirectory,
        ),
      ),
    );
  }

  @override
  int get schemaVersion => 3;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      // v1 -> v2: completions table (S5).
      if (from < 2) await m.createTable(completions);
      // v2 -> v3: reminder time and app settings (S10).
      if (from < 3) {
        await m.addColumn(habits, habits.reminderMinutes);
        await m.createTable(appSettings);
      }
    },
    beforeOpen: (details) async {
      // SQLite ignores foreign keys unless this is on for every connection.
      // Without it, deleting a habit would leave its completions behind.
      await customStatement('PRAGMA foreign_keys = ON');
    },
  );
}

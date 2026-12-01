import 'package:drift/drift.dart' show DatabaseConnection, Value;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:flutter_test/flutter_test.dart';

// The old schemas are written by hand, exactly as each version left them on a
// device. They must never follow later changes to the table classes.

const _habitsV1 = '''
  CREATE TABLE "habits" (
    "id" TEXT NOT NULL,
    "name" TEXT NOT NULL,
    "icon_key" TEXT NOT NULL,
    "color" TEXT NOT NULL,
    "daily_target" INTEGER NOT NULL CHECK ("daily_target" >= 1),
    "schedule" INTEGER NOT NULL,
    "created_at" INTEGER NOT NULL,
    PRIMARY KEY ("id")
  )
''';

const _completionsV2 = '''
  CREATE TABLE "completions" (
    "habit_id" TEXT NOT NULL REFERENCES habits (id) ON DELETE CASCADE,
    "day" TEXT NOT NULL,
    "count" INTEGER NOT NULL CHECK ("count" >= 1),
    "target" INTEGER NOT NULL CHECK ("target" >= 1),
    PRIMARY KEY ("habit_id", "day")
  )
''';

const _insertHabit =
    'INSERT INTO habits '
    '(id, name, icon_key, color, daily_target, schedule, created_at) '
    "VALUES ('h1', 'Read', 'book', 'orange', 2, 127, 1700000000)";

const _insertCompletion =
    'INSERT INTO completions (habit_id, day, count, target) '
    "VALUES ('h1', '2026-11-30', 1, 2)";

/// An in-memory database that already holds [statements] at [version]. Opening
/// it with [AppDatabase] runs the real migration.
AppDatabase _openAt(int version, List<String> statements) {
  final db = AppDatabase(
    DatabaseConnection(
      NativeDatabase.memory(
        setup: (rawDb) {
          statements.forEach(rawDb.execute);
          rawDb.execute('PRAGMA user_version = $version');
        },
      ),
      closeStreamsSynchronously: true,
    ),
  );
  addTearDown(db.close);
  return db;
}

Future<int> _userVersion(AppDatabase db) async {
  final row = await db.customSelect('PRAGMA user_version').getSingle();
  return row.read<int>('user_version');
}

/// What version 3 added must work on an upgraded database, constraint
/// included.
Future<void> _expectVersion3(AppDatabase db) async {
  final habit = await db.select(db.habits).getSingle();
  expect(habit.reminderMinutes, isNull);

  await db.habitsDao.updateById(
    'h1',
    const HabitsCompanion(reminderMinutes: Value(540)),
  );
  expect((await db.select(db.habits).getSingle()).reminderMinutes, 540);

  await expectLater(
    db.habitsDao.updateById(
      'h1',
      const HabitsCompanion(reminderMinutes: Value(1440)),
    ),
    throwsA(anything),
  );

  expect(await db.select(db.appSettings).get(), isEmpty);
  expect(await _userVersion(db), 3);
}

void main() {
  test('v1 -> v3 keeps habits, adds completions and cascade works', () async {
    final db = _openAt(1, [_habitsV1, _insertHabit]);

    final habit = await db.select(db.habits).getSingle();
    expect(habit.name, 'Read');
    expect(habit.dailyTarget, 2);
    expect(habit.schedule, HabitSchedule.everyDay());

    await _expectVersion3(db);

    final written = await db.completionsDao.setCount(
      habitId: 'h1',
      day: CalendarDay(2026, 11, 20),
      count: 2,
    );
    expect(written, isTrue);
    expect((await db.select(db.completions).getSingle()).target, 2);

    await db.habitsDao.deleteById('h1');
    expect(await db.select(db.completions).get(), isEmpty);
  });

  test('v2 -> v3 keeps habits and completions', () async {
    final db = _openAt(2, [
      _habitsV1,
      _completionsV2,
      _insertHabit,
      _insertCompletion,
    ]);

    await _expectVersion3(db);

    final completion = await db.select(db.completions).getSingle();
    expect(completion.day, CalendarDay(2026, 11, 30));
    expect(completion.count, 1);
    expect(completion.target, 2);
  });
}

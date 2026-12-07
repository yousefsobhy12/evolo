import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/preferences/data/preferences_repository_impl.dart';
import 'package:evolo/dev/debug_flags.dart';
import 'package:evolo/features/settings/data/export_json_encoder.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  late AppDatabase database;

  setUp(() {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(database.close);
  });

  tearDown(() {
    // A static flag leaks between tests: always leave it off.
    DebugFlags.simulateSlowLoading = false;
  });

  /// A fresh process: the in-memory flag is gone, only the stored row
  /// remains — exactly what a hot restart or a relaunch looks like.
  Future<void> simulateRestart() async {
    DebugFlags.simulateSlowLoading = false;
    await DebugFlags.restore(database);
  }

  test('restore reads off when nothing is stored', () async {
    await DebugFlags.restore(database);

    expect(DebugFlags.simulateSlowLoading, isFalse);
  });

  test('persists on across a simulated restart', () async {
    await DebugFlags.persist(database, true);
    await simulateRestart();

    expect(DebugFlags.simulateSlowLoading, isTrue);
  });

  test('persists off across a simulated restart', () async {
    await DebugFlags.persist(database, true);
    await DebugFlags.persist(database, false);
    await simulateRestart();

    expect(DebugFlags.simulateSlowLoading, isFalse);
  });

  test('persisting off deletes the row', () async {
    await DebugFlags.persist(database, true);
    await DebugFlags.persist(database, false);

    final rows = await database.select(database.appSettings).get();
    expect(rows, isEmpty);
  });

  test('restore treats an unknown stored value as off', () async {
    await database
        .into(database.appSettings)
        .insertOnConflictUpdate(
          AppSettingsCompanion.insert(
            settingKey: 'debug_slow_loading',
            settingValue: 'banana',
          ),
        );
    await DebugFlags.restore(database);

    expect(DebugFlags.simulateSlowLoading, isFalse);
  });

  test('the stored flag never reaches the user-data export', () async {
    await DebugFlags.persist(database, true);

    final loaded = await PreferencesRepositoryImpl(database).load();
    final preferences = loaded.getOrElse(
      (failure) => fail('preferences failed to load: $failure'),
    );
    final json = const ExportJsonEncoder().encode(
      DataExport(
        exportedAt: DateTime.utc(2026, 12, 7),
        habits: const [],
        completions: const [],
        preferences: preferences,
      ),
    );

    // The debug row is ignored by the user preferences and the encoder
    // only writes the named UserPreferences fields.
    expect(json, isNot(contains('debug')));
    expect(json, isNot(contains('slow_loading')));
  });
}

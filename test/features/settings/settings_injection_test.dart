import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/habits_injection.dart';
import 'package:evolo/features/settings/domain/services/export_file_saver.dart';
import 'package:evolo/features/settings/domain/usecases/get_data_export.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/settings_injection.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';

import '../../helpers/register_preferences.dart';

void main() {
  late GetIt getIt;

  setUp(() {
    getIt = GetIt.asNewInstance();
    addTearDown(getIt.reset);
    getIt.registerSingleton<AppDatabase>(
      AppDatabase(
        DatabaseConnection(
          NativeDatabase.memory(),
          closeStreamsSynchronously: true,
        ),
      ),
      dispose: (database) => database.close(),
    );
    registerPreferences(getIt);
    registerHabitsFeature(getIt);
    registerSettingsFeature(getIt);
  });

  test('ExportCubit is a factory', () {
    final first = getIt<ExportCubit>();
    final second = getIt<ExportCubit>();
    addTearDown(first.close);
    addTearDown(second.close);

    expect(first, isNot(same(second)));
  });

  test('the file saver is registered by its interface', () {
    expect(getIt<ExportFileSaver>(), isA<ExportFileSaver>());
  });

  test('GetDataExport reads the real repositories', () async {
    await getIt<HabitRepository>().createHabit(
      name: 'Read',
      iconKey: 'book',
      color: HabitColor.green,
      dailyTarget: 1,
      schedule: HabitSchedule.everyDay(),
    );

    final export = (await getIt<GetDataExport>()()).toNullable()!;

    expect([for (final habit in export.habits) habit.name], ['Read']);
  });
}

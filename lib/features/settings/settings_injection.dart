import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/settings/data/export_json_encoder.dart';
import 'package:evolo/features/settings/data/file_picker_export_file_saver.dart';
import 'package:evolo/features/settings/domain/services/export_file_saver.dart';
import 'package:evolo/features/settings/domain/usecases/get_data_export.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:get_it/get_it.dart';

/// Registers what the settings screens need beyond the preferences (those
/// are core). It reads the habits feature's repositories, so
/// `registerHabitsFeature` must run too.
void registerSettingsFeature(GetIt getIt) {
  getIt
    ..registerLazySingleton<GetDataExport>(
      () => GetDataExport(
        habits: getIt<HabitRepository>(),
        completions: getIt<CompletionRepository>(),
        preferences: getIt<PreferencesRepository>(),
      ),
    )
    ..registerLazySingleton<ExportFileSaver>(
      () => FilePickerExportFileSaver(const ExportJsonEncoder()),
    )
    // A screen Cubit: every profile page gets its own (and closes it).
    ..registerFactory<ExportCubit>(
      () => ExportCubit(getIt<GetDataExport>(), getIt<ExportFileSaver>()),
    );
}

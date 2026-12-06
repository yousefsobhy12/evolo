import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/errors/guard.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:fpdart/fpdart.dart';

/// Reads everything the user owns, once, for the "export data" button.
///
/// The repositories only offer streams for habits and completions, so each
/// is read with `first`: the current list, then the subscription is dropped.
/// That keeps their contracts as they are.
///
/// The habits and the completions are read one after the other, not in one
/// transaction. A habit deleted in between would leave completions that
/// belong to nobody, so those are dropped: the file never contradicts
/// itself.
final class GetDataExport {
  /// [now] is injected so a test can fix the time.
  new({
    required HabitRepository habits,
    required CompletionRepository completions,
    required PreferencesRepository preferences,
    DateTime Function()? now,
  }) : _habits = habits,
       _completions = completions,
       _preferences = preferences,
       _now = now ?? DateTime.now;

  final HabitRepository _habits;
  final CompletionRepository _completions;
  final PreferencesRepository _preferences;
  final DateTime Function() _now;

  Future<Either<Failure, DataExport>> call() => guard(() async {
    final habitList = await _habits.watchHabits().first;
    final completionList = await _completions.watchAll().first;
    final stored = await _preferences.load();

    return habitList.flatMap(
      (habits) => completionList.flatMap(
        (completions) => stored.map((preferences) {
          final ids = {for (final habit in habits) habit.id};
          return DataExport(
            exportedAt: _now(),
            habits: habits,
            completions: [
              for (final completion in completions)
                if (ids.contains(completion.habitId)) completion,
            ],
            preferences: preferences,
          );
        }),
      ),
    );
  });
}

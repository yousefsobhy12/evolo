import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:evolo/features/settings/domain/usecases/get_data_export.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_preferences_repository.dart';

class MockHabitRepository extends Mock implements HabitRepository {}

class MockCompletionRepository extends Mock implements CompletionRepository {}

void main() {
  late MockHabitRepository habitRepository;
  late MockCompletionRepository completionRepository;
  late FakePreferencesRepository preferencesRepository;
  final fixedNow = DateTime.utc(2026, 12, 7, 10);

  Habit habit(String id) => Habit(
    id: id,
    name: 'Habit $id',
    iconKey: 'book',
    color: HabitColor.green,
    dailyTarget: 2,
    schedule: HabitSchedule.everyDay(),
    createdAt: DateTime.utc(2026, 3),
  );

  Completion completion(String habitId, int day) => Completion(
    habitId: habitId,
    day: CalendarDay(2026, 12, day),
    count: 1,
    target: 2,
  );

  Stream<Either<Failure, List<Habit>>> habitsOf(List<Habit> habits) =>
      Stream.value(Right(habits));

  Stream<Either<Failure, List<Completion>>> completionsOf(
    List<Completion> completions,
  ) => Stream.value(Right(completions));

  GetDataExport build() => GetDataExport(
    habits: habitRepository,
    completions: completionRepository,
    preferences: preferencesRepository,
    now: () => fixedNow,
  );

  setUp(() {
    habitRepository = MockHabitRepository();
    completionRepository = MockCompletionRepository();
    preferencesRepository = FakePreferencesRepository(
      const UserPreferences(
        themeMode: AppThemeMode.dark,
        digitStyle: DigitStyle.arabicIndic,
        name: 'Joe',
        avatarKey: 'preset:03',
      ),
    );
    when(() => habitRepository.watchHabits())
        .thenAnswer((_) => habitsOf([habit('a'), habit('b')]));
    when(() => completionRepository.watchAll()).thenAnswer(
      (_) => completionsOf([completion('a', 1), completion('b', 2)]),
    );
  });

  test('collects the habits, completions and preferences', () async {
    final result = await build()();

    expect(
      result,
      Right<Failure, DataExport>(
        DataExport(
          exportedAt: fixedNow,
          habits: [habit('a'), habit('b')],
          completions: [completion('a', 1), completion('b', 2)],
          preferences: preferencesRepository.stored,
        ),
      ),
    );
  });

  test('works with nothing stored yet', () async {
    when(() => habitRepository.watchHabits()).thenAnswer((_) => habitsOf([]));
    when(() => completionRepository.watchAll())
        .thenAnswer((_) => completionsOf([]));

    final export = (await build()()).toNullable()!;

    expect(export.habits, isEmpty);
    expect(export.completions, isEmpty);
  });

  test('drops completions of a habit that is no longer there', () async {
    when(() => completionRepository.watchAll()).thenAnswer(
      (_) => completionsOf([
        completion('a', 1),
        completion('gone', 2),
        completion('a', 3),
      ]),
    );

    final export = (await build()()).toNullable()!;

    expect(export.completions, [completion('a', 1), completion('a', 3)]);
  });

  test('reads the time when it is called, not when it is built', () async {
    var calls = 0;
    final useCase = GetDataExport(
      habits: habitRepository,
      completions: completionRepository,
      preferences: preferencesRepository,
      now: () => fixedNow.add(Duration(hours: calls++)),
    );

    final first = (await useCase()).toNullable()!;
    final second = (await useCase()).toNullable()!;

    expect(first.exportedAt, fixedNow);
    expect(second.exportedAt, fixedNow.add(const Duration(hours: 1)));
  });

  group('failures', () {
    const databaseFailure = Left<Failure, DataExport>(DatabaseFailure());

    test('habits that cannot be read', () async {
      when(() => habitRepository.watchHabits())
          .thenAnswer((_) => Stream.value(const Left(DatabaseFailure())));

      expect(await build()(), databaseFailure);
    });

    test('completions that cannot be read', () async {
      when(() => completionRepository.watchAll())
          .thenAnswer((_) => Stream.value(const Left(DatabaseFailure())));

      expect(await build()(), databaseFailure);
    });

    test('preferences that cannot be read', () async {
      preferencesRepository.failure = const DatabaseFailure();

      expect(await build()(), databaseFailure);
    });

    test('a stream that throws is a failure, never thrown', () async {
      when(() => habitRepository.watchHabits())
          .thenAnswer((_) => Stream.error(StateError('boom')));

      final result = await build()();

      expect(result.isLeft(), isTrue);
      expect(result.getLeft().toNullable(), isA<UnexpectedFailure>());
    });

    test('an exception is a database failure', () async {
      when(() => completionRepository.watchAll())
          .thenAnswer((_) => Stream.error(Exception('disk')));

      final result = await build()();

      expect(result.getLeft().toNullable(), isA<DatabaseFailure>());
    });
  });
}

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:evolo/features/settings/domain/services/export_file_saver.dart';
import 'package:evolo/features/settings/domain/usecases/get_data_export.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/fake_preferences_repository.dart';

class MockHabitRepository extends Mock implements HabitRepository;

class MockCompletionRepository extends Mock implements CompletionRepository;

/// Records what it was asked to save and answers with [answer], or waits for
/// [gate] first.
class FakeExportFileSaver implements ExportFileSaver {
  Either<Failure, ExportSaveResult> answer = const Right(
    ExportSaveResult.saved,
  );
  Future<void>? gate;
  final saved = <DataExport>[];

  @override
  Future<Either<Failure, ExportSaveResult>> save(DataExport export) async {
    saved.add(export);
    await gate;
    return answer;
  }
}

void main() {
  late FakePreferencesRepository preferences;
  late FakeExportFileSaver saver;

  ExportCubit build() {
    final habits = MockHabitRepository();
    final completions = MockCompletionRepository();
    when(habits.watchHabits).thenAnswer(
      (_) => Stream<Either<Failure, List<Habit>>>.value(const Right([])),
    );
    when(completions.watchAll).thenAnswer(
      (_) => Stream<Either<Failure, List<Completion>>>.value(const Right([])),
    );
    return ExportCubit(
      GetDataExport(
        habits: habits,
        completions: completions,
        preferences: preferences,
      ),
      saver,
    );
  }

  setUp(() {
    preferences = FakePreferencesRepository();
    saver = FakeExportFileSaver();
  });

  test('starts idle', () => expect(build().state, ExportStatus.idle));

  blocTest<ExportCubit, ExportStatus>(
    'saved: working, then saved, and the saver got the data',
    build: build,
    act: (cubit) => cubit.export(),
    expect: () => [ExportStatus.working, ExportStatus.saved],
    verify: (_) => expect(saver.saved, hasLength(1)),
  );

  blocTest<ExportCubit, ExportStatus>(
    'closing the dialog goes back to idle, with nothing to report',
    build: () {
      saver.answer = const Right(ExportSaveResult.cancelled);
      return build();
    },
    act: (cubit) => cubit.export(),
    expect: () => [ExportStatus.working, ExportStatus.idle],
  );

  blocTest<ExportCubit, ExportStatus>(
    'a file that could not be saved fails',
    build: () {
      saver.answer = const Left(UnexpectedFailure());
      return build();
    },
    act: (cubit) => cubit.export(),
    expect: () => [ExportStatus.working, ExportStatus.failed],
  );

  blocTest<ExportCubit, ExportStatus>(
    'data that could not be read fails, and nothing is saved',
    build: () {
      preferences.failure = const DatabaseFailure();
      return build();
    },
    act: (cubit) => cubit.export(),
    expect: () => [ExportStatus.working, ExportStatus.failed],
    verify: (_) => expect(saver.saved, isEmpty),
  );

  blocTest<ExportCubit, ExportStatus>(
    'a second try after a result reports again',
    build: build,
    act: (cubit) async {
      await cubit.export();
      await cubit.export();
    },
    expect: () => [
      ExportStatus.working,
      ExportStatus.saved,
      ExportStatus.working,
      ExportStatus.saved,
    ],
  );

  test('a tap while the dialog is open does nothing', () async {
    final gate = Completer<void>();
    saver.gate = gate.future;
    final cubit = build();
    addTearDown(cubit.close);

    final first = cubit.export();
    await pumpEventQueue();
    await cubit.export();
    gate.complete();
    await first;

    expect(saver.saved, hasLength(1));
    expect(cubit.state, ExportStatus.saved);
  });

  test('closing while the dialog is open does not throw', () async {
    final gate = Completer<void>();
    saver.gate = gate.future;
    final cubit = build();

    final pending = cubit.export();
    await pumpEventQueue();
    await cubit.close();
    gate.complete();

    await expectLater(pending, completes);
  });
}

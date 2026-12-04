import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/reminders/data/reminder_prompt_repository_impl.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  late AppDatabase database;
  late ReminderPromptRepositoryImpl repository;

  setUp(() {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(database.close);
    repository = ReminderPromptRepositoryImpl(database);
  });

  test('is not dismissed at first', () async {
    expect(
      await repository.isSetUpDismissed(),
      const Right<Failure, bool>(false),
    );
  });

  test('stays dismissed, even when dismissed twice', () async {
    await repository.dismissSetUp();
    final again = await repository.dismissSetUp();

    expect(again.isRight(), isTrue);
    expect(
      await repository.isSetUpDismissed(),
      const Right<Failure, bool>(true),
    );
  });
}

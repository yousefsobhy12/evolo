import 'package:evolo/core/errors/failure.dart';
import 'package:fpdart/fpdart.dart';

/// Remembers that the user closed the invitation to set a reminder.
abstract interface class ReminderPromptRepository {
  Future<Either<Failure, bool>> isSetUpDismissed();

  Future<Either<Failure, Unit>> dismissSetUp();
}

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/l10n.dart';

/// The SnackBar text for a save or delete that did not happen. Only the
/// habit limit has a message of its own: anything else is the general one.
String habitActionFailureMessage(AppLocalizations l10n, Failure failure) {
  return switch (failure) {
    ValidationFailure(reason: ValidationReason.habitLimitReached) =>
      l10n.habitLimitReached,
    _ => l10n.actionErrorMessage,
  };
}

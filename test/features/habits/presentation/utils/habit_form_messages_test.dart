import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/features/habits/presentation/utils/habit_form_messages.dart';
import 'package:flutter/widgets.dart' show Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final locale in const [Locale('en'), Locale('ar')]) {
    group(locale.languageCode, () {
      final l10n = lookupAppLocalizations(locale);

      test('the habit limit has its own message', () {
        expect(
          habitActionFailureMessage(
            l10n,
            const ValidationFailure(ValidationReason.habitLimitReached),
          ),
          l10n.habitLimitReached,
        );
      });

      test('anything else is the general message', () {
        for (final failure in const <Failure>[
          DatabaseFailure(),
          NotFoundFailure(),
          UnexpectedFailure(),
          ValidationFailure(ValidationReason.nameEmpty),
        ]) {
          expect(
            habitActionFailureMessage(l10n, failure),
            l10n.actionErrorMessage,
            reason: '$failure',
          );
        }
      });

      test('the two messages are different', () {
        expect(l10n.habitLimitReached, isNot(l10n.actionErrorMessage));
      });
    });
  }
}

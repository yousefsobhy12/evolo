import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/presentation/utils/reminder_texts_builder.dart';
import 'package:flutter/widgets.dart' show FlutterError, Locale;
import 'package:flutter_test/flutter_test.dart';

void main() {
  for (final code in ['ar', 'en']) {
    test('$code words come from its own ARB file', () {
      final l10n = lookupAppLocalizations(Locale(code));

      expect(
        reminderTextsFor(code),
        ReminderTexts(
          channelName: l10n.reminderChannelName,
          channelDescription: l10n.reminderChannelDescription,
          reminderBody: l10n.reminderNotificationBody,
          refreshTitle: l10n.reminderRefreshTitle,
          refreshBody: l10n.reminderRefreshBody,
        ),
      );
    });
  }

  test('the two languages give different words', () {
    expect(reminderTextsFor('ar'), isNot(reminderTextsFor('en')));
  });

  test('every word is filled in', () {
    for (final code in ['ar', 'en']) {
      final texts = reminderTextsFor(code);
      for (final word in [
        texts.channelName,
        texts.channelDescription,
        texts.reminderBody,
        texts.refreshTitle,
        texts.refreshBody,
      ]) {
        expect(word.trim(), isNotEmpty, reason: code);
      }
    }
  });

  test('a language the app does not have is an error, not a guess', () {
    expect(() => reminderTextsFor('fr'), throwsA(isA<FlutterError>()));
  });
}

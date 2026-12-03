import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:flutter/widgets.dart' show Locale;

/// The notification words in [languageCode] (`ar` or `en`), read from the ARB
/// files like every other text of the app.
///
/// Notifications are made outside the widget tree, so there is no
/// `BuildContext` to ask. The habit's name, which is the title of a reminder,
/// is never translated: it stays as the user typed it.
///
/// Throws for a language the app does not support. The sync catches that and
/// reports it as a failure.
ReminderTexts reminderTextsFor(String languageCode) {
  final l10n = lookupAppLocalizations(Locale(languageCode));
  return ReminderTexts(
    channelName: l10n.reminderChannelName,
    channelDescription: l10n.reminderChannelDescription,
    reminderBody: l10n.reminderNotificationBody,
    refreshTitle: l10n.reminderRefreshTitle,
    refreshBody: l10n.reminderRefreshBody,
  );
}

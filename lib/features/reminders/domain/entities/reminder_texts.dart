import 'package:equatable/equatable.dart';

/// The words notifications are written with, already in the user's language.
///
/// They are fixed when a reminder is scheduled, because the app is not running
/// when it fires. So a language change means scheduling again.
final class ReminderTexts extends Equatable {
  const new({
    required this.channelName,
    required this.channelDescription,
    required this.reminderBody,
    required this.refreshTitle,
    required this.refreshBody,
  });

  /// Shown in the system's notification settings.
  final String channelName;
  final String channelDescription;

  /// Under the habit name.
  final String reminderBody;

  /// The "open Evolo so your reminders continue" notification.
  final String refreshTitle;
  final String refreshBody;

  @override
  List<Object> get props => [
    channelName,
    channelDescription,
    reminderBody,
    refreshTitle,
    refreshBody,
  ];
}

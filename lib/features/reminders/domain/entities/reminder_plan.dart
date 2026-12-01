import 'package:equatable/equatable.dart';
import 'package:evolo/features/reminders/domain/entities/planned_reminder.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';

/// Everything that should be scheduled right now. It replaces whatever was
/// scheduled before; it is never merged with it.
final class ReminderPlan extends Equatable {
  new({required List<PlannedReminder> reminders, this.refreshAt})
    : reminders = List.unmodifiable(reminders);

  /// In the order they fire.
  final List<PlannedReminder> reminders;

  /// The first reminder that did not fit in the plan. The "open Evolo so your
  /// reminders continue" notification goes here, so the user hears from the
  /// app at the moment it would otherwise go silent. Null when no habit has a
  /// reminder.
  final ReminderMoment? refreshAt;

  @override
  List<Object?> get props => [reminders, refreshAt];
}

import 'package:equatable/equatable.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_moment.dart';

/// One notification that should exist: which habit, and when.
final class PlannedReminder extends Equatable {
  const new({
    required this.habitId,
    required this.habitName,
    required this.moment,
  });

  final String habitId;

  /// Becomes the notification title, exactly as the user typed it.
  final String habitName;

  final ReminderMoment moment;

  @override
  List<Object> get props => [habitId, habitName, moment];

  @override
  String toString() => '$habitId at $moment';
}

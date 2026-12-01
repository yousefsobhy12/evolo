import 'package:equatable/equatable.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';

/// A wall-clock date and time with no time zone: "2026-12-01 at 09:00".
///
/// Turning it into a real instant needs the device's time zone, which is the
/// scheduler's job. Not a [DateTime] on purpose: a local `DateTime` silently
/// moves times that do not exist on the day clocks jump forward.
final class ReminderMoment extends Equatable {
  const new({required this.day, required this.time});

  final CalendarDay day;
  final ReminderTime time;

  @override
  List<Object> get props => [day, time];

  @override
  String toString() => '$day $time';
}

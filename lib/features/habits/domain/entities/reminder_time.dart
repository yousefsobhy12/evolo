import 'package:equatable/equatable.dart';

/// The time of day a habit reminds at: wall-clock hour and minute, with no
/// date and no time zone. "9:00" stays 9:00 when the clocks change or the
/// user travels. The moment it fires is worked out when it is scheduled.
///
/// The domain's own type because `TimeOfDay` belongs to Flutter.
final class ReminderTime extends Equatable {
  /// Throws [ArgumentError] for a time that does not exist.
  factory(int hour, int minute) {
    if (hour < 0 || hour > 23 || minute < 0 || minute > 59) {
      throw ArgumentError('Invalid reminder time: $hour:$minute');
    }
    return ReminderTime._(hour, minute);
  }

  /// The reverse of [minutesAfterMidnight]. Throws [ArgumentError] outside
  /// 0..[maxMinutesAfterMidnight].
  factory fromMinutesAfterMidnight(int minutes) {
    if (minutes < 0 || minutes > maxMinutesAfterMidnight) {
      throw ArgumentError.value(minutes, 'minutes', 'Not a time of day');
    }
    return ReminderTime._(minutes ~/ 60, minutes % 60);
  }

  const new _(this.hour, this.minute);

  /// 23:59.
  static const int maxMinutesAfterMidnight = 24 * 60 - 1;

  final int hour;
  final int minute;

  /// 0 (00:00) to [maxMinutesAfterMidnight]: one number to store and sort.
  int get minutesAfterMidnight => hour * 60 + minute;

  @override
  List<Object> get props => [hour, minute];

  @override
  String toString() =>
      '${hour.toString().padLeft(2, '0')}:'
      '${minute.toString().padLeft(2, '0')}';
}

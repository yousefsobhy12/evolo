import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';

/// The setting as a day of the habits feature.
extension WeekStartWeekday on WeekStart {
  Weekday get weekday => switch (this) {
    WeekStart.saturday => Weekday.saturday,
    WeekStart.sunday => Weekday.sunday,
    WeekStart.monday => Weekday.monday,
  };
}

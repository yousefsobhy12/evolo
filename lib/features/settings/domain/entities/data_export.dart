import 'package:equatable/equatable.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';

/// Everything the user can take out of the app: what they track, what they
/// did, and who they are in it. Plain data: turning it into a file is the
/// data layer's job.
final class DataExport extends Equatable {
  const new({
    required this.exportedAt,
    required this.habits,
    required this.completions,
    required this.preferences,
  });

  /// When the export was made.
  final DateTime exportedAt;

  /// In the order the repository lists them (oldest first).
  final List<Habit> habits;

  /// Only completions of the habits above, ordered by habit then day.
  final List<Completion> completions;

  /// The settings and the profile (name and avatar).
  final UserPreferences preferences;

  @override
  List<Object> get props => [exportedAt, habits, completions, preferences];
}

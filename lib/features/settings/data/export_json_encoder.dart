import 'dart:convert';

import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';

/// Writes a [DataExport] as the JSON file the user keeps.
///
/// The keys and the values below are a contract with every file already
/// handed out: never rename one. A change that an older reader could not
/// understand raises [formatVersion]; adding a key does not.
///
/// ```json
/// {
///   "app": "evolo",
///   "formatVersion": 1,
///   "exportedAt": "2026-12-07T10:00:00.000Z",
///   "profile": {"name": "Joe", "avatar": "preset:03"},
///   "settings": {"language": "arabic", "themeMode": "system", ...},
///   "habits": [{"id": ..., "name": ..., "days": ["monday", ...], ...}],
///   "completions": [{"habitId": ..., "day": "2026-12-06", ...}]
/// }
/// ```
///
/// - Times are UTC (`exportedAt`, `createdAt`). A reminder is a wall-clock
///   `HH:mm` with no zone, like in the app.
/// - A null stays in the file as `null`, so a reader can tell "none" from
///   "this version did not write it". `language: null` means the app follows
///   the device.
/// - Enums are written by name, `days` in week order (Monday first).
/// - Completions are one flat list, like in the database.
/// - Hand written, not `json_serializable`: five small shapes, and every key
///   is visible in one place.
final class ExportJsonEncoder {
  const new();

  static const String appId = 'evolo';
  static const int formatVersion = 1;

  /// Indented and readable: the user may open it, and it is small.
  String encode(DataExport export) =>
      const JsonEncoder.withIndent('  ').convert(toMap(export));

  Map<String, Object?> toMap(DataExport export) {
    final preferences = export.preferences;
    return {
      'app': appId,
      'formatVersion': formatVersion,
      'exportedAt': _time(export.exportedAt),
      'profile': {'name': preferences.name, 'avatar': preferences.avatarKey},
      'settings': {
        'language': preferences.language?.name,
        'themeMode': preferences.themeMode.name,
        'digitStyle': preferences.digitStyle.name,
        'weekStart': preferences.weekStart.name,
      },
      'habits': [for (final habit in export.habits) _habit(habit)],
      'completions': [
        for (final completion in export.completions) _completion(completion),
      ],
    };
  }

  Map<String, Object?> _habit(Habit habit) {
    final days = habit.schedule.days.toList()
      ..sort((a, b) => a.index.compareTo(b.index));
    return {
      'id': habit.id,
      'name': habit.name,
      'iconKey': habit.iconKey,
      'color': habit.color.name,
      'dailyTarget': habit.dailyTarget,
      'days': [for (final day in days) day.name],
      'reminderTime': _reminder(habit.reminderTime),
      'createdAt': _time(habit.createdAt),
    };
  }

  Map<String, Object?> _completion(Completion completion) => {
    'habitId': completion.habitId,
    'day': completion.day.toIsoString(),
    'count': completion.count,
    'target': completion.target,
  };

  String _time(DateTime time) => time.toUtc().toIso8601String();

  String? _reminder(ReminderTime? time) {
    if (time == null) return null;
    final hour = time.hour.toString().padLeft(2, '0');
    final minute = time.minute.toString().padLeft(2, '0');
    return '$hour:$minute';
  }
}

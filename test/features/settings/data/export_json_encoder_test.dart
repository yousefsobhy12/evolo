import 'dart:convert';

import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/settings/data/export_json_encoder.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  const encoder = ExportJsonEncoder();

  DataExport export({
    List<Habit> habits = const [],
    List<Completion> completions = const [],
    UserPreferences preferences = const UserPreferences(),
  }) => DataExport(
    exportedAt: DateTime.utc(2026, 12, 7, 10, 30, 15),
    habits: habits,
    completions: completions,
    preferences: preferences,
  );

  Habit habit({
    String name = 'Read',
    Set<Weekday>? days,
    ReminderTime? reminderTime,
  }) => Habit(
    id: 'h1',
    name: name,
    iconKey: 'book',
    color: HabitColor.pink,
    dailyTarget: 3,
    schedule: days == null ? HabitSchedule.everyDay() : HabitSchedule(days),
    createdAt: DateTime.utc(2026, 3, 1, 12),
    reminderTime: reminderTime,
  );

  Map<String, Object?> decode(DataExport data) =>
      jsonDecode(encoder.encode(data)) as Map<String, Object?>;

  test('the whole file, key by key', () {
    final json = decode(
      export(
        habits: [
          habit(
            days: {Weekday.sunday, Weekday.monday},
            reminderTime: ReminderTime(9, 5),
          ),
        ],
        completions: [
          Completion(
            habitId: 'h1',
            day: CalendarDay(2026, 12, 6),
            count: 2,
            target: 3,
          ),
        ],
        preferences: const UserPreferences(
          language: AppLanguage.arabic,
          themeMode: AppThemeMode.dark,
          digitStyle: DigitStyle.arabicIndic,
          weekStart: WeekStart.monday,
          name: 'Joe',
          avatarKey: 'preset:03',
        ),
      ),
    );

    expect(json, {
      'app': 'evolo',
      'formatVersion': 1,
      'exportedAt': '2026-12-07T10:30:15.000Z',
      'profile': {'name': 'Joe', 'avatar': 'preset:03'},
      'settings': {
        'language': 'arabic',
        'themeMode': 'dark',
        'digitStyle': 'arabicIndic',
        'weekStart': 'monday',
      },
      'habits': [
        {
          'id': 'h1',
          'name': 'Read',
          'iconKey': 'book',
          'color': 'pink',
          'dailyTarget': 3,
          'days': ['monday', 'sunday'],
          'reminderTime': '09:05',
          'createdAt': '2026-03-01T12:00:00.000Z',
        },
      ],
      'completions': [
        {'habitId': 'h1', 'day': '2026-12-06', 'count': 2, 'target': 3},
      ],
    });
  });

  test('nothing chosen stays in the file as null', () {
    final json = decode(export(habits: [habit()]));

    expect(json['profile'], {'name': null, 'avatar': null});
    expect((json['settings']! as Map)['language'], isNull);
    expect((json['settings']! as Map).containsKey('language'), isTrue);
    expect(((json['habits']! as List).single as Map)['reminderTime'], isNull);
  });

  test('an empty app is still a valid file', () {
    final json = decode(export());

    expect(json['habits'], isEmpty);
    expect(json['completions'], isEmpty);
    expect(json['formatVersion'], ExportJsonEncoder.formatVersion);
  });

  test('days come in week order, whatever order the set had', () {
    final json = decode(
      export(
        habits: [
          habit(days: {Weekday.sunday, Weekday.wednesday, Weekday.monday}),
        ],
      ),
    );

    expect(((json['habits']! as List).single as Map)['days'], [
      'monday',
      'wednesday',
      'sunday',
    ]);
  });

  test('habits and completions keep the order they were given', () {
    final json = decode(
      export(
        habits: [
          habit(name: 'B'),
          habit(name: 'A'),
        ],
      ),
    );

    expect(
      [for (final h in json['habits']! as List) (h as Map)['name']],
      ['B', 'A'],
    );
  });

  test('Arabic, emoji and quotes survive a round trip', () {
    const name = r'قراءة "كتاب" 📚\';
    final json = decode(
      export(
        habits: [habit(name: name)],
        preferences: const UserPreferences(name: 'يوسف'),
      ),
    );

    expect(((json['habits']! as List).single as Map)['name'], name);
    expect((json['profile']! as Map)['name'], 'يوسف');
  });

  test(r'Arabic is written as it is, not as \u escapes', () {
    final text = encoder.encode(
      export(preferences: const UserPreferences(name: 'يوسف')),
    );

    expect(text, contains('يوسف'));
    expect(text, isNot(contains(r'\u')));
  });

  test('the text is indented, so a person can read it', () {
    final text = encoder.encode(export());

    expect(text, startsWith('{\n  "app": "evolo",'));
  });

  test('times are written in UTC with a Z', () {
    // The same moment as a local time: the file must still say 12:00 UTC.
    final local = DateTime.utc(2026, 3, 1, 12).toLocal();
    final json = decode(
      export(
        habits: [
          Habit(
            id: 'h1',
            name: 'Read',
            iconKey: 'book',
            color: HabitColor.orange,
            dailyTarget: 1,
            schedule: HabitSchedule.everyDay(),
            createdAt: local,
          ),
        ],
      ),
    );

    expect(
      ((json['habits']! as List).single as Map)['createdAt'],
      '2026-03-01T12:00:00.000Z',
    );
  });
}

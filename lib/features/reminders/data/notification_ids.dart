import 'package:evolo/core/utils/calendar_day.dart';

/// The Android id of every notification the app creates.
///
/// A new notification replaces a shown one that has the same id. So the id is
/// derived from habit + day: rescheduling can never make tomorrow's reminder
/// overwrite a different one the user has not read yet.
abstract final class NotificationIds {
  static const int refresh = 1;
  static const int test = 2;

  static const int _reserved = 100;

  /// FNV-1a. `String.hashCode` is not used because Dart does not promise the
  /// same value in a later version, and these ids outlive the process.
  static int forReminder(String habitId, CalendarDay day) {
    var hash = 0x811c9dc5;
    for (final unit in '$habitId/${day.toIsoString()}'.codeUnits) {
      hash = ((hash ^ unit) * 0x01000193) & 0xffffffff;
    }
    // Android ids are signed 32-bit; stay positive and above the reserved ones.
    return _reserved + hash % (0x7fffffff - _reserved);
  }
}

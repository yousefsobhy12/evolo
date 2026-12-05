import 'package:equatable/equatable.dart';
import 'package:evolo/core/l10n/digit_style.dart';

// The names of these values are stored on the user's phone: never rename one.

enum AppLanguage { arabic, english }

enum AppThemeMode { system, light, dark }

enum WeekStart { saturday, sunday, monday }

/// The choices the user makes in the settings.
class UserPreferences extends Equatable {
  const new({
    this.language,
    this.themeMode = AppThemeMode.system,
    this.digitStyle = DigitStyle.latin,
    this.weekStart = WeekStart.saturday,
  });

  /// Null until the user picks one: the app then follows the device.
  final AppLanguage? language;
  final AppThemeMode themeMode;
  final DigitStyle digitStyle;
  final WeekStart weekStart;

  UserPreferences copyWith({
    AppLanguage? language,
    AppThemeMode? themeMode,
    DigitStyle? digitStyle,
    WeekStart? weekStart,
  }) {
    return UserPreferences(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      digitStyle: digitStyle ?? this.digitStyle,
      weekStart: weekStart ?? this.weekStart,
    );
  }

  @override
  List<Object?> get props => [language, themeMode, digitStyle, weekStart];
}

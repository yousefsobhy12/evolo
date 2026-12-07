import 'package:equatable/equatable.dart';
import 'package:evolo/core/errors/failure.dart';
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
    this.name,
    this.avatarKey,
    this.onboardingSeen = false,
  });

  static const int maxNameLength = 30;

  /// How long [raw] is for the length rule. [validateName] uses this same
  /// measure, so a character counter in the UI can never disagree with the
  /// rule. Surrounding whitespace is not counted (the name is kept trimmed).
  /// It counts UTF-16 code units, so an emoji counts as 2, as in a habit name.
  static int nameLength(String raw) => raw.trim().length;

  /// Why [raw] cannot be the name, or null when it can. A blank text is fine:
  /// it means "no name".
  static ValidationReason? validateName(String raw) =>
      nameLength(raw) > maxNameLength ? ValidationReason.nameTooLong : null;

  /// The name as it is kept: trimmed, or null when nothing is left.
  static String? normalizeName(String raw) {
    final name = raw.trim();
    return name.isEmpty ? null : name;
  }

  /// Null until the user picks one: the app then follows the device.
  final AppLanguage? language;
  final AppThemeMode themeMode;
  final DigitStyle digitStyle;
  final WeekStart weekStart;

  /// What the Today greeting calls the user. Null when the user gave none,
  /// never blank and never padded with spaces (see [normalizeName]).
  final String? name;

  /// The avatar the user picked, as a key the UI understands (`preset:03`).
  /// Null when none. The domain does not know the keys, so a key from a
  /// newer version of the app is kept as it is.
  final String? avatarKey;

  /// Whether the user has finished onboarding. False on a fresh install:
  /// the router sends the user to onboarding until this is true.
  final bool onboardingSeen;

  UserPreferences copyWith({
    AppLanguage? language,
    AppThemeMode? themeMode,
    DigitStyle? digitStyle,
    WeekStart? weekStart,
    // A function, so `() => null` can remove the name: a plain `String?`
    // could not tell "keep it" from "remove it".
    String? Function()? name,
    String? Function()? avatarKey,
    bool? onboardingSeen,
  }) {
    return UserPreferences(
      language: language ?? this.language,
      themeMode: themeMode ?? this.themeMode,
      digitStyle: digitStyle ?? this.digitStyle,
      weekStart: weekStart ?? this.weekStart,
      name: name != null ? name() : this.name,
      avatarKey: avatarKey != null ? avatarKey() : this.avatarKey,
      onboardingSeen: onboardingSeen ?? this.onboardingSeen,
    );
  }

  @override
  List<Object?> get props => [
    language,
    themeMode,
    digitStyle,
    weekStart,
    name,
    avatarKey,
    onboardingSeen,
  ];
}

import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults: device language, system theme, Latin, Saturday', () {
    const preferences = UserPreferences();

    expect(preferences.language, isNull);
    expect(preferences.themeMode, AppThemeMode.system);
    expect(preferences.digitStyle, DigitStyle.latin);
    expect(preferences.weekStart, WeekStart.saturday);
  });

  test('copyWith changes each field and keeps the others', () {
    const start = UserPreferences();

    final changed = start
        .copyWith(language: AppLanguage.english)
        .copyWith(themeMode: AppThemeMode.dark)
        .copyWith(digitStyle: DigitStyle.arabicIndic)
        .copyWith(weekStart: WeekStart.monday);

    expect(
      changed,
      const UserPreferences(
        language: AppLanguage.english,
        themeMode: AppThemeMode.dark,
        digitStyle: DigitStyle.arabicIndic,
        weekStart: WeekStart.monday,
      ),
    );
    expect(changed.copyWith(), changed);
    expect(changed, isNot(start));
  });
}

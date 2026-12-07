import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('defaults: device language, system theme, Latin, Saturday, no name', () {
    const preferences = UserPreferences();

    expect(preferences.language, isNull);
    expect(preferences.themeMode, AppThemeMode.system);
    expect(preferences.digitStyle, DigitStyle.latin);
    expect(preferences.weekStart, WeekStart.saturday);
    expect(preferences.name, isNull);
    expect(preferences.avatarKey, isNull);
    expect(preferences.onboardingSeen, isFalse);
  });

  test('copyWith changes each field and keeps the others', () {
    const start = UserPreferences();

    final changed = start
        .copyWith(language: AppLanguage.english)
        .copyWith(themeMode: AppThemeMode.dark)
        .copyWith(digitStyle: DigitStyle.arabicIndic)
        .copyWith(weekStart: WeekStart.monday)
        .copyWith(onboardingSeen: true);

    expect(
      changed,
      const UserPreferences(
        language: AppLanguage.english,
        themeMode: AppThemeMode.dark,
        digitStyle: DigitStyle.arabicIndic,
        weekStart: WeekStart.monday,
        onboardingSeen: true,
      ),
    );
    expect(changed.copyWith(), changed);
    expect(changed, isNot(start));
  });

  group('name', () {
    test('copyWith sets it, keeps it, and a function removes it', () {
      final named = const UserPreferences().copyWith(name: () => 'Joe');

      expect(named.name, 'Joe');
      expect(named.copyWith(themeMode: AppThemeMode.dark).name, 'Joe');
      expect(named.copyWith(name: () => null).name, isNull);
    });

    test('is part of the equality', () {
      expect(
        const UserPreferences(name: 'Joe'),
        const UserPreferences(name: 'Joe'),
      );
      expect(
        const UserPreferences(name: 'Joe'),
        isNot(const UserPreferences(name: 'Sam')),
      );
      expect(
        const UserPreferences(name: 'Joe'),
        isNot(const UserPreferences()),
      );
    });

    test('normalizeName trims, and a blank text is no name', () {
      expect(UserPreferences.normalizeName('  Joe  '), 'Joe');
      expect(UserPreferences.normalizeName('Joe Sobhy'), 'Joe Sobhy');
      expect(UserPreferences.normalizeName(''), isNull);
      expect(UserPreferences.normalizeName(' \n\t '), isNull);
    });

    test('the length ignores the spaces around the name', () {
      expect(UserPreferences.nameLength('  Joe '), 3);
      expect(UserPreferences.nameLength('   '), 0);
    });

    test('up to 30 characters are valid, and a blank text too', () {
      expect(UserPreferences.validateName('a' * 30), isNull);
      expect(UserPreferences.validateName(' ${'a' * 30} '), isNull);
      expect(UserPreferences.validateName(''), isNull);
      expect(UserPreferences.validateName('   '), isNull);
    });

    test('more than 30 characters are too long', () {
      expect(
        UserPreferences.validateName('a' * 31),
        ValidationReason.nameTooLong,
      );
    });
  });

  group('onboarding seen', () {
    test('copyWith sets it, keeps it, and clears it again', () {
      final seen = const UserPreferences().copyWith(onboardingSeen: true);

      expect(seen.onboardingSeen, isTrue);
      expect(seen.copyWith(name: () => 'Joe').onboardingSeen, isTrue);
      expect(seen.copyWith(onboardingSeen: false).onboardingSeen, isFalse);
    });

    test('is part of the equality', () {
      expect(
        const UserPreferences(onboardingSeen: true),
        isNot(const UserPreferences()),
      );
      expect(
        const UserPreferences(onboardingSeen: true),
        const UserPreferences(onboardingSeen: true),
      );
    });
  });

  group('avatar key', () {
    test('copyWith sets it, keeps it, and a function removes it', () {
      final picked = const UserPreferences().copyWith(
        avatarKey: () => 'preset:03',
      );

      expect(picked.avatarKey, 'preset:03');
      expect(picked.copyWith(name: () => 'Joe').avatarKey, 'preset:03');
      expect(picked.copyWith(avatarKey: () => null).avatarKey, isNull);
    });

    test('is part of the equality', () {
      expect(
        const UserPreferences(avatarKey: 'preset:03'),
        isNot(const UserPreferences(avatarKey: 'preset:04')),
      );
      expect(
        const UserPreferences(avatarKey: 'preset:03'),
        isNot(const UserPreferences()),
      );
    });
  });
}

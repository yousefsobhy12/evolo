import 'package:equatable/equatable.dart';
import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:material_ui/material_ui.dart';

class PreferencesState extends Equatable {
  const new({
    required this.deviceLanguage,
    this.preferences = const UserPreferences(),
    this.saveFailure,
  });

  final UserPreferences preferences;

  /// Used until the user picks a language.
  final AppLanguage deviceLanguage;

  /// Set when the last choice could not be saved.
  final Failure? saveFailure;

  AppLanguage get language => preferences.language ?? deviceLanguage;

  Locale get locale => switch (language) {
    AppLanguage.arabic => const Locale('ar'),
    AppLanguage.english => const Locale('en'),
  };

  ThemeMode get themeMode => switch (preferences.themeMode) {
    AppThemeMode.system => ThemeMode.system,
    AppThemeMode.light => ThemeMode.light,
    AppThemeMode.dark => ThemeMode.dark,
  };

  @override
  List<Object?> get props => [preferences, deviceLanguage, saveFailure];
}

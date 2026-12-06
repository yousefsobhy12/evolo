import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:flutter/widgets.dart';

/// Gives the chosen [WeekStart] to the widgets that order the days of a week.
class WeekStartScope extends InheritedWidget {
  const new({required this.weekStart, required super.child, super.key});

  final WeekStart weekStart;

  /// Saturday when there is no scope above, as in most widget tests.
  static WeekStart of(BuildContext context) =>
      context.dependOnInheritedWidgetOfExactType<WeekStartScope>()?.weekStart ??
      WeekStart.saturday;

  @override
  bool updateShouldNotify(WeekStartScope oldWidget) =>
      weekStart != oldWidget.weekStart;
}

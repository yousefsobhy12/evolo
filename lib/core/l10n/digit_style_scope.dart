import 'package:evolo/core/l10n/digit_style.dart';
import 'package:flutter/widgets.dart';

/// Gives the chosen [DigitStyle] to everything below it. Whatever reads it
/// rebuilds when it changes.
class DigitStyleScope extends InheritedWidget {
  const new({required this.digitStyle, required super.child, super.key});

  final DigitStyle digitStyle;

  /// Latin when there is no scope above, as in most widget tests.
  static DigitStyle of(BuildContext context) =>
      context
          .dependOnInheritedWidgetOfExactType<DigitStyleScope>()
          ?.digitStyle ??
      DigitStyle.latin;

  @override
  bool updateShouldNotify(DigitStyleScope oldWidget) =>
      digitStyle != oldWidget.digitStyle;
}

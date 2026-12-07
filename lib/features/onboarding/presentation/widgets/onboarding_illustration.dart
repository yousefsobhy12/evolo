import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// A simple flat illustration for an onboarding page, drawn from shapes and
/// icons only: a big soft circle with one large icon, and two small accent
/// dots. It is original artwork in the spirit of the Tangerine reference
/// (flat, warm, one idea per page), not a copy of its illustrations.
///
/// Decoration only: screen readers skip it and read the title instead.
class OnboardingIllustration extends StatelessWidget {
  const new({
    required this.icon,
    required this.accentA,
    required this.accentB,
    super.key,
  });

  /// The one idea of the page, drawn large in the middle.
  final IconData icon;

  /// The two small accent dots, in tile colors.
  final Color accentA;
  final Color accentB;

  static const double _circle = 200;
  static const double _icon = 88;
  static const double _dotA = 28;
  static const double _dotB = 20;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ExcludeSemantics(
      child: SizedBox(
        width: _circle + _dotA,
        height: _circle + _dotA,
        child: Stack(
          alignment: Alignment.center,
          children: [
            Container(
              width: _circle,
              height: _circle,
              decoration: BoxDecoration(
                color: colors.reminderCard,
                shape: BoxShape.circle,
              ),
              child: Icon(icon, size: _icon, color: colors.textAccent),
            ),
            PositionedDirectional(
              top: 0,
              end: 0,
              child: Container(
                width: _dotA,
                height: _dotA,
                decoration: BoxDecoration(
                  color: accentA,
                  shape: BoxShape.circle,
                ),
              ),
            ),
            PositionedDirectional(
              bottom: AppSpacing.s8,
              start: 0,
              child: Container(
                width: _dotB,
                height: _dotB,
                decoration: BoxDecoration(
                  color: accentB,
                  shape: BoxShape.circle,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

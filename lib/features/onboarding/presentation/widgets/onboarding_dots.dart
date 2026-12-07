import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// The page dots under an onboarding page: one per page, the current one a
/// wide pill in the primary color. Indicators only, not buttons: the pages
/// change with Next, Skip and swiping.
class OnboardingDots extends StatelessWidget {
  const new({required this.count, required this.current, super.key});

  final int count;

  /// Zero-based index of the page shown.
  final int current;

  /// The dots row, for tests.
  static const ValueKey<String> dotsKey = ValueKey('onboardingDots');

  /// One dot, for tests.
  static ValueKey<String> dotKey(int index) => ValueKey('onboardingDot$index');

  static const double _dot = 8;
  static const double _activeWidth = 24;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.select;

    return ExcludeSemantics(
      child: Row(
        key: dotsKey,
        mainAxisSize: MainAxisSize.min,
        children: [
          for (int index = 0; index < count; index++) ...[
            if (index > 0) const SizedBox(width: AppSpacing.s8),
            AnimatedContainer(
              key: dotKey(index),
              duration: duration,
              width: index == current ? _activeWidth : _dot,
              height: _dot,
              decoration: BoxDecoration(
                color: index == current ? colors.primary : colors.checkRing,
                borderRadius: BorderRadius.circular(AppRadius.pill),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:material_ui/material_ui.dart';

/// One grey bar that stands in for a line of text, a tile, or a card while
/// its content loads. It draws nothing but the bar: the shimmer lives on
/// [LoadingSkeleton], so the highlight sweeps across a whole panel at once
/// instead of each bar flashing on its own.
class SkeletonBox extends StatelessWidget {
  const new({
    super.key,
    required this.height,
    this.width,
    this.borderRadius = const BorderRadius.all(Radius.circular(AppRadius.tile)),
  });

  /// The width of the bar, or null to fill the space it is given.
  final double? width;

  final double height;

  /// Rounded corners from the tokens; uniform, so RTL-safe.
  final BorderRadius borderRadius;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: width,
      height: height,
      child: DecoratedBox(
        decoration: BoxDecoration(
          // The muted surface: grey on the cream background in Light, and
          // a lifted brown in Dark. Both are theme tokens, so the skeleton
          // never needs a brightness check of its own.
          color: context.colors.surfaceMuted,
          borderRadius: borderRadius,
        ),
      ),
    );
  }
}

/// The loading placeholder for a screen: grey shapes that echo the content,
/// with a slow shimmer sweeping across them while it loads.
///
/// The shimmer is `flutter_animate`'s `ShimmerEffect` and nothing else: the
/// package depends only on Flutter itself (no `material.dart` imports), so
/// it needs no compatibility bridge, and it is the only place in the app
/// that imports the package. Under Reduce Motion the shapes stay still —
/// the shimmer is the only motion here, so there is nothing else to gate.
class LoadingSkeleton extends StatelessWidget {
  const new({super.key, required this.semanticsLabel, required this.child});

  /// What a screen reader announces while the skeleton is on screen. The
  /// shapes themselves are decorative and hidden from it.
  final String semanticsLabel;

  /// The grey shapes, built from [SkeletonBox].
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final shapes = Semantics(
      label: semanticsLabel,
      child: ExcludeSemantics(child: child),
    );
    if (MediaQuery.disableAnimationsOf(context)) return shapes;
    return shapes
        .animate(onPlay: (controller) => controller.repeat())
        .shimmer(
          duration: AppMotion.shimmer,
          color: Colors.white.withValues(alpha: 0.55),
        );
  }
}

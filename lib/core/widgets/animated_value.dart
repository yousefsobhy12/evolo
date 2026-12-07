import 'package:evolo/core/theme/app_motion.dart';
import 'package:material_ui/material_ui.dart';

/// A value that swaps with a short fade and a small slide when it changes.
///
/// The child is keyed by [value], so a new value fades the old one out and
/// the new one in. With Reduce Motion on, the swap is instant.
class AnimatedValue extends StatelessWidget {
  const new({required this.value, required this.child, super.key});

  /// What identifies the value on screen: a new one starts the swap.
  final String value;

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reduceMotion ? Duration.zero : AppMotion.select,
      transitionBuilder: (child, animation) => FadeTransition(
        opacity: animation,
        child: SlideTransition(
          position: Tween<Offset>(
            begin: const Offset(0, 0.25),
            end: Offset.zero,
          ).animate(animation),
          child: child,
        ),
      ),
      child: KeyedSubtree(key: ValueKey(value), child: child),
    );
  }
}

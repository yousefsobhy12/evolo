import 'package:evolo/core/theme/app_motion.dart';
import 'package:material_ui/material_ui.dart';

/// A sliver that fades its child in from transparent whenever the child's
/// key changes — a page moving from one state to another (loading to list,
/// list to error, and back).
///
/// There is no `SliverAnimatedSwitcher` in the framework: stacking two
/// slivers for a cross-fade would need a custom render sliver. A fade-in
/// is the same soft transition for the eye — the old state leaves at once
/// and the new one appears over 200ms — without that machinery.
///
/// The first appearance is instant (the controller starts at 1): the
/// loading skeleton appears at once and runs its shimmer, and only a
/// state change fades. With "Remove animations" in the system settings
/// every change is instant too.
class SliverFadeIn extends StatefulWidget {
  const new({required this.child, super.key});

  /// A sliver, keyed by the state it shows: the fade plays when the key
  /// changes.
  final Widget child;

  @override
  State<SliverFadeIn> createState() => _SliverFadeInState();
}

class _SliverFadeInState extends State<SliverFadeIn>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: AppMotion.select,
    // First appearance: already there.
    value: 1,
  );

  @override
  void didUpdateWidget(covariant SliverFadeIn oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.child.key == widget.child.key) return;
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward(from: 0);
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // "Remove animations" switched on while the page is open: stop any
    // fade and show the content at once.
    if (MediaQuery.disableAnimationsOf(context)) _controller.value = 1;
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SliverFadeTransition(opacity: _controller, sliver: widget.child);
  }
}

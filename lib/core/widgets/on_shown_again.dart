import 'package:flutter/widgets.dart';

/// Calls [onShownAgain] each time [child] comes back on screen after being
/// hidden: its tab is selected again, or the page covering it is closed.
///
/// A tab stays alive while hidden, so `initState` does not run again. What does
/// change is the `TickerMode`: both the shell (for hidden tabs) and the
/// Navigator (for covered pages) turn it off. Reading it here means the shell
/// does not need to know which cubit each tab has.
///
/// It is not called the first time the child is built.
class OnShownAgain extends StatefulWidget {
  const new({required this.onShownAgain, required this.child, super.key});

  final VoidCallback onShownAgain;
  final Widget child;

  @override
  State<OnShownAgain> createState() => _OnShownAgainState();
}

class _OnShownAgainState extends State<OnShownAgain> {
  bool? _wasShown;

  /// Runs again whenever the `TickerMode` above changes.
  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final isShown = TickerMode.valuesOf(context).enabled;
    final isBack = isShown && _wasShown == false;
    _wasShown = isShown;
    if (!isBack) return;

    // This runs during a build, where calling setState on a parent throws, so
    // the callback waits for the end of the frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) widget.onShownAgain();
    });
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

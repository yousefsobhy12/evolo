import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:material_ui/material_ui.dart';

/// One row of a glass menu: a value, its label and icon, and whether it is
/// the current choice (shown with a checkmark and a subtle pill tint).
class GlassMenuItem<T> {
  const new({
    required this.value,
    required this.label,
    required this.icon,
    this.selected = false,
  });

  final T value;
  final String label;
  final IconData icon;
  final bool selected;
}

/// A small popup menu in the iOS 17 style: a round button that opens a
/// frosted-glass panel ([GlassSurface]) with one row per [GlassMenuItem],
/// anchored under the button.
///
/// Flutter's stock [PopupMenuButton] cannot do this: its route paints a
/// plain [Material] and exposes no slot for a [BackdropFilter], so a real
/// blur needs this small custom route. Positioning follows the stock menu:
/// under the button, growing towards the closer screen edge, clamped 8pt
/// from the edges, flipping above the button when there is no room below.
/// The open animation is the same fade-and-scale as a stock menu, and it
/// is skipped entirely when reduce motion is on.
///
/// Keyboard arrow navigation is not carried over from the stock menu —
/// this is a touch-first menu; dismissing works with a tap outside, the
/// back button, or a choice.
class GlassMenuButton<T> extends StatelessWidget {
  const new({
    super.key,
    required this.icon,
    required this.tooltip,
    required this.items,
    required this.onSelected,
    this.size = 48,
  }) : assert(size >= 48, 'The touch target must be at least 48');

  /// The button icon. It stays the same whatever is selected — the menu
  /// itself shows the current choice, so the button never has to.
  final IconData icon;

  /// Required: the button has no text, so this is also its spoken name.
  final String tooltip;

  final List<GlassMenuItem<T>> items;

  /// Called with the picked value. The menu is already closed by then.
  final ValueChanged<T> onSelected;

  final double size;

  Future<void> _open(BuildContext context) async {
    final button = context.findRenderObject() as RenderBox?;
    final overlay =
        Navigator.of(context).overlay?.context.findRenderObject() as RenderBox?;
    if (button == null ||
        overlay == null ||
        !button.attached ||
        !overlay.attached) {
      return;
    }
    final buttonRect =
        button.localToGlobal(Offset.zero, ancestor: overlay) & button.size;
    final result = await Navigator.of(context).push<T>(
      _GlassMenuRoute<T>(
        anchor: buttonRect,
        barrierLabel: MaterialLocalizations.of(context)
            .modalBarrierDismissLabel,
        items: items,
      ),
    );
    if (result != null) {
      onSelected(result);
    }
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return IconButton(
      onPressed: () => _open(context),
      tooltip: tooltip,
      icon: Icon(icon, size: 24),
      style: IconButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        fixedSize: Size.square(size),
        minimumSize: Size.square(size),
        shape: const CircleBorder(),
      ),
    );
  }
}

class _GlassMenuRoute<T> extends PopupRoute<T> {
  new({required this.anchor, required this.barrierLabel, required this.items});

  /// The button's rect, in overlay coordinates.
  final Rect anchor;

  @override
  final String barrierLabel;

  final List<GlassMenuItem<T>> items;

  @override
  Color? get barrierColor => Colors.transparent;

  @override
  bool get barrierDismissible => true;

  @override
  Duration get transitionDuration => AppMotion.select;

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    return CustomSingleChildLayout(
      delegate: _GlassMenuLayoutDelegate(
        anchor: anchor,
        textDirection: Directionality.of(context),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: GlassSurface(
          padding: const EdgeInsets.all(AppSpacing.s8),
          child: IntrinsicWidth(
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final item in items)
                  _GlassMenuRow<T>(
                    item: item,
                    onTap: () => Navigator.of(context).pop(item.value),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Reduce Motion: the menu appears at once, like the onboarding pages
    // jump instead of animating under the same setting.
    if (MediaQuery.of(context).disableAnimations) {
      return child;
    }
    final curved = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOut,
      reverseCurve: Curves.easeIn,
    );
    return FadeTransition(
      opacity: curved,
      child: ScaleTransition(
        scale: Tween<double>(begin: 0.96, end: 1).animate(curved),
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}

/// Positions the glass menu like the stock popup menu: under the button,
/// growing towards the closer screen edge, clamped 8pt from the screen
/// edges, and flipping above the button when there is no room below.
class _GlassMenuLayoutDelegate extends SingleChildLayoutDelegate {
  new({required this.anchor, required this.textDirection});

  final Rect anchor;
  final TextDirection textDirection;

  static const double _screenPadding = 8;
  static const double _gap = 8;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    // At most the overlay minus the screen padding on every side.
    return BoxConstraints.loose(constraints.biggest)
        .deflate(const EdgeInsets.all(_screenPadding));
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    // Horizontal: grow towards the closer edge, like the stock menu.
    double x;
    if (anchor.center.dx > size.width / 2) {
      // Button closer to the right edge: grow left, right edge aligned.
      x = anchor.right - childSize.width;
    } else if (anchor.center.dx < size.width / 2) {
      // Button closer to the left edge: grow right, left edge aligned.
      x = anchor.left;
    } else {
      // Equidistant: grow in reading direction.
      x = textDirection == TextDirection.rtl
          ? anchor.right - childSize.width
          : anchor.left;
    }
    // Vertical: under the button, unless it does not fit, then above it.
    var y = anchor.bottom + _gap;
    if (y + childSize.height > size.height - _screenPadding) {
      y = anchor.top - _gap - childSize.height;
    }
    // Clamp inside the screen padding. The constraints above guarantee
    // the menu fits, so the lower bound never exceeds the upper one.
    x = x.clamp(_screenPadding, size.width - _screenPadding - childSize.width);
    y = y.clamp(
      _screenPadding,
      size.height - _screenPadding - childSize.height,
    );
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(_GlassMenuLayoutDelegate oldDelegate) =>
      anchor != oldDelegate.anchor ||
      textDirection != oldDelegate.textDirection;
}

class _GlassMenuRow<T> extends StatelessWidget {
  const new({required this.item, required this.onTap});

  final GlassMenuItem<T> item;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final content = Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.s12,
        vertical: AppSpacing.s12,
      ),
      child: Row(
        children: [
          Icon(item.icon, size: 20, color: colors.textPrimary),
          AppSpacing.s12.hSpace,
          Text(item.label, style: TextStyle(color: colors.textPrimary)),
          const Spacer(),
          if (item.selected) ...[
            AppSpacing.s12.hSpace,
            Icon(Icons.check, size: 20, color: colors.textPrimary),
          ],
        ],
      ),
    );
    // The current choice gets a rounded pill tint; the others stay plain
    // glass, so the checkmark and the tint mark it together.
    final row = item.selected
        ? Container(
            decoration: BoxDecoration(
              color: colors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(AppRadius.tile),
            ),
            child: content,
          )
        : content;
    return Semantics(
      button: true,
      selected: item.selected,
      label: item.label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.tile),
        child: row,
      ),
    );
  }
}

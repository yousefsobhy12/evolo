import 'dart:ui';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:material_ui/material_ui.dart';

/// A frosted-glass surface in the iOS 17 style: the content behind it is
/// blurred, and a translucent tint of the theme surface sits on top, so the
/// page shows through softly while the content on the glass stays readable.
///
/// Built only from Flutter's own [BackdropFilter] — the glass packages on
/// pub.dev are thin wrappers around the same primitive, so they buy no
/// performance and would hide the Evolo tokens behind a foreign theme.
/// Keep every glass surface in the app on this widget, so the radius, blur
/// and tint stay consistent when the style is tuned on a real device.
///
/// Modal glass (sheets and dialogs) uses `modalGlassTintAlpha` over a
/// `modalGlassBarrierColor` barrier. At the default alpha over the stock dark
/// barrier the panel read as solid grey and hid the page; half tint over a
/// light barrier keeps the blurred page plainly visible while the blur and
/// tint still keep the text on the panel readable.
const double modalGlassTintAlpha = 0.5;

/// The light barrier behind modal glass: black at 0.18 alpha, instead of
/// the stock modal barrier that greyed the whole page out.
const Color modalGlassBarrierColor = Color(0x2E000000);

class GlassSurface extends StatelessWidget {
  const new({
    super.key,
    required this.child,
    this.borderRadius = const BorderRadius.all(
      Radius.circular(AppRadius.glass),
    ),
    this.blurSigma = 16,
    this.tint,
    this.tintAlpha = 0.8,
    this.padding,
  });

  /// The frosted panel. Defaults to the iOS-style glass radius.
  final BorderRadius borderRadius;

  /// Blur of the backdrop, in logical pixels. One value for both axes, so
  /// the frost looks the same in every direction.
  final double blurSigma;

  /// The color washed over the blur. Defaults to the theme surface; a dark
  /// surface (the bottom bar) passes its own tint, so the glass keeps its
  /// identity instead of turning pale.
  final Color? tint;

  /// How opaque the tint wash is. The default keeps floating chrome (the
  /// bottom bar, the theme menu) mostly solid; modal panels pass
  /// [modalGlassTintAlpha] so the page behind shows through.
  final double tintAlpha;

  final Widget child;

  /// Inside padding. The panel itself has none, so callers decide.
  final EdgeInsetsGeometry? padding;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final dark = Theme.of(context).brightness == Brightness.dark;

    // The tint is the theme surface, mostly opaque: it keeps the text on
    // the glass readable over a busy background, while the blur still
    // shows the page through. The rim is a hairline of white in Dark and
    // of black in Light, like the edge light on real glass.
    return Container(
      decoration: BoxDecoration(
        borderRadius: borderRadius,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.16),
            blurRadius: 24,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: ClipRRect(
        borderRadius: borderRadius,
        child: BackdropFilter(
          filter: ImageFilter.blur(sigmaX: blurSigma, sigmaY: blurSigma),
          child: DecoratedBox(
            decoration: BoxDecoration(
              color: (tint ?? colors.surface).withValues(alpha: tintAlpha),
              borderRadius: borderRadius,
              border: Border.all(
                color: dark
                    ? Colors.white.withValues(alpha: 0.2)
                    : Colors.black.withValues(alpha: 0.08),
              ),
            ),
            child: Padding(padding: padding ?? EdgeInsets.zero, child: child),
          ),
        ),
      ),
    );
  }
}

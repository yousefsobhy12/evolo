import 'dart:async';
import 'dart:math' as math;

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// The round button beside a habit card, on the start side.
///
/// - Goal of 1: an empty ring, which fills with a check when done.
/// - Goal above 1 ([isCounter]): a progress ring with a "+" inside, which
///   fills with a check when the goal is reached.
///
/// It only draws what it is told. The rules (what a tap does) live in
/// `TodayItem`, and the screen passes [onPressed] already decided
/// (null = disabled).
///
/// Completing a habit pops the circle and buzzes once, lightly — only when
/// the tap on this button is what completed it. A day opened already
/// completed stays still, and a failed write buzzes nothing: the state
/// never becomes completed.
class HabitCheckButton extends StatefulWidget {
  const new({
    required this.progress,
    required this.isCompleted,
    required this.isCounter,
    required this.semanticLabel,
    required this.onPressed,
    super.key,
  });

  /// 0..1, how much of the goal is done.
  final double progress;
  final bool isCompleted;
  final bool isCounter;

  /// Read by screen readers and shown as the tooltip-free label.
  final String semanticLabel;

  /// Null disables the button (for example a finished counter).
  final VoidCallback? onPressed;

  // Looks are fixed (like the other tokens): 36 drawn inside a 48 tap target.
  static const double _size = 36;
  static const double _tapTarget = 48;

  @override
  State<HabitCheckButton> createState() => _HabitCheckButtonState();
}

class _HabitCheckButtonState extends State<HabitCheckButton>
    with SingleTickerProviderStateMixin {
  /// Set by a tap on this button, read (and cleared) on the next update:
  /// only a completion that follows a tap gets the pop and the buzz.
  bool _tapped = false;

  late final AnimationController _pop = AnimationController(
    vsync: this,
    duration: AppMotion.pop,
  );

  /// 1 -> 1.15 -> 1, out fast and back slower.
  late final Animation<double> _popScale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1,
        end: 1.15,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 40,
    ),
    TweenSequenceItem(
      tween: Tween<double>(
        begin: 1.15,
        end: 1,
      ).chain(CurveTween(curve: Curves.easeIn)),
      weight: 60,
    ),
  ]).animate(_pop);

  @override
  void didUpdateWidget(covariant HabitCheckButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    final tapped = _tapped;
    _tapped = false;
    if (tapped && !oldWidget.isCompleted && widget.isCompleted) {
      unawaited(HapticFeedback.lightImpact());
      if (!MediaQuery.disableAnimationsOf(context)) {
        _pop.forward(from: 0);
      }
    }
  }

  @override
  void dispose() {
    _pop.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // "Remove animations" in the system settings: the ring fills and the
    // circle fills at once, with no pop.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : AppMotion.select;

    return Semantics(
      button: true,
      enabled: widget.onPressed != null,
      label: widget.semanticLabel,
      excludeSemantics: true,
      onTap: widget.onPressed,
      child: InkResponse(
        onTap: widget.onPressed == null
            ? null
            : () {
                _tapped = true;
                widget.onPressed!();
              },
        radius: HabitCheckButton._tapTarget / 2,
        child: SizedBox.square(
          dimension: HabitCheckButton._tapTarget,
          child: Center(
            child: ScaleTransition(
              scale: _popScale,
              child: SizedBox.square(
                dimension: HabitCheckButton._size,
                child: Stack(
                  alignment: Alignment.center,
                  children: [
                    // The circle sits on the screen background, so it brings
                    // its own surface. First in the stack: under the ring.
                    DecoratedBox(
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: colors.surface,
                      ),
                      child: const SizedBox.square(
                        dimension: HabitCheckButton._size,
                      ),
                    ),
                    TweenAnimationBuilder<double>(
                      tween: Tween<double>(
                        end: widget.isCounter ? widget.progress : 0,
                      ),
                      duration: duration,
                      builder: (context, value, _) => CustomPaint(
                        size: const Size.square(HabitCheckButton._size),
                        painter: _RingPainter(
                          progress: value,
                          trackColor: colors.checkRing,
                          // The ring sits on the card surface: bright
                          // `primary` is 2.41:1 there and the progress is
                          // unreadable. `textAccent` is 4.52:1, the same
                          // orange, darker. S13: Yousef's call by eye — if
                          // the bright ring looked better, this line reverts.
                          arcColor: colors.textAccent,
                        ),
                      ),
                    ),
                    AnimatedContainer(
                      duration: duration,
                      width: HabitCheckButton._size,
                      height: HabitCheckButton._size,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: widget.isCompleted
                            ? colors.primary
                            : Colors.transparent,
                      ),
                    ),
                    if (widget.isCompleted)
                      Icon(Icons.check, size: 20, color: colors.onPrimary)
                    else if (widget.isCounter)
                      Icon(Icons.add, size: 20, color: colors.textSecondary),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _RingPainter extends CustomPainter {
  const new({
    required this.progress,
    required this.trackColor,
    required this.arcColor,
  });

  static const double _stroke = 2.5;

  final double progress;
  final Color trackColor;
  final Color arcColor;

  @override
  void paint(Canvas canvas, Size size) {
    // Inset by half the stroke so the line stays inside the box.
    final rect = (Offset.zero & size).deflate(_stroke / 2);

    final track = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..color = trackColor;
    canvas.drawOval(rect, track);

    if (progress <= 0) return;
    final arc = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = _stroke
      ..strokeCap = StrokeCap.round
      ..color = arcColor;
    // Starts at 12 o'clock and goes clockwise.
    canvas.drawArc(rect, -math.pi / 2, 2 * math.pi * progress, false, arc);
  }

  @override
  bool shouldRepaint(covariant _RingPainter old) =>
      old.progress != progress ||
      old.trackColor != trackColor ||
      old.arcColor != arcColor;
}

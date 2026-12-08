import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:material_ui/material_ui.dart';

/// The square of one day, used by the heatmap and by its legend, so the two
/// can never look different.
///
/// It draws the day's status only. The outlines of today and of the selected
/// day belong to the grid.
class HabitHeatmapCell extends StatelessWidget {
  const new({required this.status, this.isAtLeastHalf = false, super.key});

  static const double size = 18;
  static const double radius = 5;

  final HabitDayStatus status;

  /// Picks the shade of a partial day.
  final bool isAtLeastHalf;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // Every displayed day is its own square. Days with nothing done —
    // missed, frozen, rest, still open, before the habit started and in
    // the future — are all the empty square, so the whole grid reads as
    // individual days instead of blank space.
    final isEmpty = switch (status) {
      HabitDayStatus.completed || HabitDayStatus.partial => false,
      _ => true,
    };
    final fill = switch (status) {
      HabitDayStatus.completed => colors.heatFull,
      HabitDayStatus.partial => isAtLeastHalf ? colors.heatMid : colors.heatLow,
      _ => colors.heatEmpty,
    };

    // A snowflake and a dot, so these two never depend on color alone.
    final mark = switch (status) {
      HabitDayStatus.frozen => Icon(
        Icons.ac_unit,
        size: 12,
        color: colors.textPrimary,
      ),
      HabitDayStatus.rest => DecoratedBox(
        decoration: BoxDecoration(
          color: colors.textSecondary,
          shape: BoxShape.circle,
        ),
        child: const SizedBox.square(dimension: 4),
      ),
      _ => null,
    };

    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: fill,
          // The empty square is white in Light, like the card behind it,
          // so its edge and a soft shadow are what make each untouched
          // day visible as its own square.
          border: isEmpty ? Border.all(color: colors.outline, width: 1) : null,
          boxShadow: isEmpty
              ? [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.16),
                    blurRadius: 3,
                    offset: const Offset(0, 1),
                  ),
                ]
              : null,
          borderRadius: BorderRadius.circular(radius),
        ),
        child: Center(child: mark),
      ),
    );
  }
}

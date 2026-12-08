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

    final fill = switch (status) {
      HabitDayStatus.completed => colors.heatFull,
      HabitDayStatus.partial => isAtLeastHalf ? colors.heatMid : colors.heatLow,
      HabitDayStatus.frozen ||
      HabitDayStatus.missed ||
      HabitDayStatus.open => colors.heatEmpty,
      HabitDayStatus.rest ||
      HabitDayStatus.beforeStart ||
      HabitDayStatus.future => null,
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
          color: colors.checkRing,
          shape: BoxShape.circle,
        ),
        child: const SizedBox.square(dimension: 4),
      ),
      _ => null,
    };

    return SizedBox.square(
      dimension: size,
      child: fill == null
          ? Center(child: mark)
          : DecoratedBox(
              decoration: BoxDecoration(
                color: fill,
                // The empty step is close to the surface (1.41 in Light,
                // 1.75 in Dark), so its edge is drawn: without it the grid
                // of untouched days is invisible.
                border: fill == colors.heatEmpty
                    ? Border.all(color: colors.outline, width: 1)
                    : null,
                borderRadius: BorderRadius.circular(radius),
              ),
              child: Center(child: mark),
            ),
    );
  }
}

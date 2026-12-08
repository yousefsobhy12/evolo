import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap_cell.dart';
import 'package:flutter/semantics.dart';
import 'package:material_ui/material_ui.dart';

/// The history grid: one column per week, one row per weekday.
///
/// The weekday letters stay in place and the weeks scroll. It opens on the
/// newest week. In Arabic the whole grid mirrors by itself: the oldest week
/// is on the right.
///
/// Pure UI: it draws a [HabitHistory] and reports the day that was pressed.
class HabitHeatmap extends StatelessWidget {
  const new({
    required this.history,
    required this.selectedDay,
    required this.onSelectDay,
    this.previousDay,
    this.nextDay,
    super.key,
  });

  /// A cell and the room around it for the selection outline. Also the
  /// height of a row and the width of a week.
  static const double pitch = 22;

  static Key cellKey(CalendarDay day) =>
      ValueKey('heatmap-day-${day.toIsoString()}');

  final HabitHistory history;

  /// The outlined day. Null outlines nothing.
  final CalendarDay? selectedDay;

  final ValueChanged<CalendarDay> onSelectDay;

  /// The pickable day before / after the described one. Null at the ends
  /// of the grid: then the screen reader offers no action that way.
  final CalendarDay? previousDay;
  final CalendarDay? nextDay;

  @override
  Widget build(BuildContext context) {
    final formatters = context.formatters;
    // Grows with the system font, so the month names are not squeezed.
    final monthRowHeight = MediaQuery.textScalerOf(context).scale(20);

    // One spoken summary instead of hundreds of tiny cells.
    // The whole grid fades in once when it first appears — one fade for
    // 371 cells, never one per cell. A plain TweenAnimationBuilder rather
    // than flutter_animate: its zero-delay timer would leave a pending
    // timer behind in tests that never settle the frame.
    //
    // The grid paints into its own layer: scrolling the page, or the fade
    // above it, does not repaint 371 cells.
    final grid = RepaintBoundary(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: EdgeInsetsDirectional.only(top: monthRowHeight),
            child: _WeekdayLabels(week: history.weeks.last),
          ),
          AppSpacing.s8.hSpace,
          // `reverse` starts the scroll at its end: the newest week, in both
          // text directions.
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            reverse: true,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _MonthLabels(weeks: history.weeks, height: monthRowHeight),
                Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    for (final week in history.weeks)
                      Column(
                        children: [
                          for (final day in week)
                            _DaySlot(
                              key: cellKey(day.day),
                              day: day,
                              isSelected: day.day == selectedDay,
                              onSelect: onSelectDay,
                            ),
                        ],
                      ),
                  ],
                ),
              ],
            ),
          ).flexible(),
        ],
      ),
    );

    return Semantics(
      container: true,
      label: formatters.digits(
        context.l10n.heatmapSemantics(
          history.weeks.length,
          history.countOf(HabitDayStatus.completed),
          history.countOf(HabitDayStatus.partial),
          history.countOf(HabitDayStatus.missed),
          history.countOf(HabitDayStatus.frozen),
        ),
      ),
      // A swipe through the grid is invisible to a screen reader, so the
      // summary itself offers the step to the day before and after.
      customSemanticsActions: {
        if (previousDay != null)
          CustomSemanticsAction(label: context.l10n.previousDay): () =>
              onSelectDay(previousDay!),
        if (nextDay != null)
          CustomSemanticsAction(label: context.l10n.nextDay): () =>
              onSelectDay(nextDay!),
      },
      excludeSemantics: true,
      child: MediaQuery.disableAnimationsOf(context)
          ? grid
          : TweenAnimationBuilder<double>(
              tween: Tween<double>(begin: 0, end: 1),
              duration: AppMotion.reveal,
              builder: (_, opacity, child) =>
                  Opacity(opacity: opacity, child: child),
              child: grid,
            ),
    );
  }
}

/// One cell with its outlines and its press.
class _DaySlot extends StatelessWidget {
  const new({
    required this.day,
    required this.isSelected,
    required this.onSelect,
    super.key,
  });

  final HabitHistoryDay day;
  final bool isSelected;
  final ValueChanged<CalendarDay> onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    // Days before the habit and future days are blank and cannot be pressed.
    final isBlank =
        day.status == HabitDayStatus.beforeStart ||
        day.status == HabitDayStatus.future;

    Widget cell = HabitHeatmapCell(
      status: day.status,
      isAtLeastHalf: day.isAtLeastHalf,
    );
    // Today: an outline on the edge of the cell.
    if (day.isToday) {
      cell = DecoratedBox(
        position: DecorationPosition.foreground,
        decoration: BoxDecoration(
          border: Border.all(color: colors.textPrimary, width: 1.5),
          borderRadius: BorderRadius.circular(HabitHeatmapCell.radius),
        ),
        child: cell,
      );
    }

    return GestureDetector(
      // The whole slot takes the press, not only the colored square.
      behavior: HitTestBehavior.opaque,
      onTap: isBlank ? null : () => onSelect(day.day),
      child: SizedBox.square(
        dimension: HabitHeatmap.pitch,
        child: DecoratedBox(
          // The selected day: a second outline around the cell, so it is
          // still told apart when it is also today.
          decoration: isSelected && !isBlank
              ? BoxDecoration(
                  border: Border.all(color: colors.textPrimary, width: 1.5),
                  borderRadius: BorderRadius.circular(
                    HabitHeatmapCell.radius + 2,
                  ),
                )
              : const BoxDecoration(),
          child: Center(child: cell),
        ),
      ),
    );
  }
}

/// One letter per row, in the order of the grid's days.
class _WeekdayLabels extends StatelessWidget {
  const new({required this.week});

  final List<HabitHistoryDay> week;

  @override
  Widget build(BuildContext context) {
    final formatters = context.formatters;

    return Column(
      children: [
        for (final day in week)
          SizedBox(
            width: 20,
            height: HabitHeatmap.pitch,
            // The rows are a fixed height, so a big font stops here.
            child: FittedBox(
              fit: BoxFit.scaleDown,
              child: Text(
                formatters.weekdayNarrow(day.day.toDateTime()),
                style: context.textTheme.bodySmall,
              ),
            ),
          ),
      ],
    );
  }
}

/// A month name above the first of its weeks. A week belongs to the month of
/// its last day, so the name starts at the week holding the 1st.
class _MonthLabels extends StatelessWidget {
  const new({required this.weeks, required this.height});

  /// A month with fewer weeks on screen has no room for its name.
  static const int _minWeeks = 2;

  final List<List<HabitHistoryDay>> weeks;
  final double height;

  @override
  Widget build(BuildContext context) {
    final formatters = context.formatters;
    final groups = <({CalendarDay day, int weeks})>[];
    for (final week in weeks) {
      final day = week.last.day;
      if (groups.isNotEmpty && groups.last.day.month == day.month) {
        groups.last = (day: groups.last.day, weeks: groups.last.weeks + 1);
      } else {
        groups.add((day: day, weeks: 1));
      }
    }

    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final group in groups)
          SizedBox(
            width: group.weeks * HabitHeatmap.pitch,
            height: height,
            child: group.weeks < _minWeeks
                ? null
                : Align(
                    alignment: AlignmentDirectional.centerStart,
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        formatters.monthShort(group.day.toDateTime()),
                        style: context.textTheme.bodySmall,
                      ),
                    ),
                  ),
          ),
      ],
    );
  }
}

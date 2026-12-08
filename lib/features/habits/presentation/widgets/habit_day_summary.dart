import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/animated_value.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:material_ui/material_ui.dart';

/// The two lines under the heatmap: which day is picked, and what happened on
/// it. Read only: completing belongs to Today.
class HabitDaySummary extends StatelessWidget {
  const new({required this.day, required this.showYear, super.key});

  final HabitHistoryDay day;

  /// The grid can reach back a year, where "Wednesday, March 18" could mean
  /// two different days.
  final bool showYear;

  @override
  Widget build(BuildContext context) {
    final formatters = context.formatters;
    final date = day.day.toDateTime();
    final dateText = showYear
        ? formatters.fullDateWithYear(date)
        : formatters.fullDate(date);

    // One spoken item: the date, then what happened.
    return MergeSemantics(
      child: AnimatedValue(
        value: day.day.toIsoString(),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              day.isToday
                  ? '${context.l10n.heatmapToday} · $dateText'
                  : dateText,
              style: context.textTheme.titleMedium,
            ),
            AppSpacing.s4.vSpace,
            Text(
              _description(context),
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _description(BuildContext context) {
    final l10n = context.l10n;

    // "Partial · 3 of 8 done".
    String withProgress(String state) {
      final progress = context.formatters.digits(
        l10n.habitProgressSemantics(day.count, day.target),
      );
      return '$state · $progress';
    }

    return switch (day.status) {
      // A goal of 1 is done or not: "1 of 1" would say nothing new.
      HabitDayStatus.completed =>
        day.target > 1
            ? withProgress(l10n.heatmapCompleted)
            : l10n.heatmapCompleted,
      // The grid shows only the shade, so this line is where the user learns
      // that a freeze was spent here.
      HabitDayStatus.partial =>
        day.isCoveredByFreeze
            ? '${withProgress(l10n.heatmapPartial)} · ${l10n.detailsFreezeUsed}'
            : withProgress(l10n.heatmapPartial),
      // With nothing done there is no stored goal to count against.
      HabitDayStatus.frozen => l10n.heatmapFrozen,
      // Never with numbers: the goal of that day may not be today's goal.
      HabitDayStatus.missed => l10n.heatmapMissed,
      HabitDayStatus.open => l10n.detailsDayOpen,
      HabitDayStatus.rest => l10n.heatmapRest,
      // The cubit never selects these.
      HabitDayStatus.beforeStart || HabitDayStatus.future => '',
    };
  }
}

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap_cell.dart';
import 'package:material_ui/material_ui.dart';

/// What each look of a heatmap cell means.
class HabitHeatmapLegend extends StatelessWidget {
  const new({required this.showPartial, super.key});

  /// A habit with a goal of 1 never has a partial day, so its legend does
  /// not mention one.
  final bool showPartial;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Wrap(
      spacing: AppSpacing.s16,
      runSpacing: AppSpacing.s8,
      children: [
        _Item(
          label: l10n.heatmapCompleted,
          swatches: const [HabitHeatmapCell(status: HabitDayStatus.completed)],
        ),
        if (showPartial)
          _Item(
            label: l10n.heatmapPartial,
            swatches: const [
              HabitHeatmapCell(status: HabitDayStatus.partial),
              HabitHeatmapCell(
                status: HabitDayStatus.partial,
                isAtLeastHalf: true,
              ),
            ],
          ),
        _Item(
          label: l10n.heatmapMissed,
          swatches: const [HabitHeatmapCell(status: HabitDayStatus.missed)],
        ),
        _Item(
          label: l10n.heatmapFrozen,
          swatches: const [HabitHeatmapCell(status: HabitDayStatus.frozen)],
        ),
        _Item(
          label: l10n.heatmapRest,
          swatches: const [HabitHeatmapCell(status: HabitDayStatus.rest)],
        ),
        _Item(
          label: l10n.heatmapToday,
          swatches: [
            DecoratedBox(
              position: DecorationPosition.foreground,
              decoration: BoxDecoration(
                border: Border.all(
                  color: context.colors.textPrimary,
                  width: 1.5,
                ),
                borderRadius: BorderRadius.circular(HabitHeatmapCell.radius),
              ),
              child: const HabitHeatmapCell(status: HabitDayStatus.open),
            ),
          ],
        ),
      ],
    );
  }
}

class _Item extends StatelessWidget {
  const new({required this.label, required this.swatches});

  final String label;
  final List<Widget> swatches;

  @override
  Widget build(BuildContext context) {
    // The label alone says nothing to a screen reader about a color, and the
    // heatmap has its own spoken summary.
    return ExcludeSemantics(
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          for (final swatch in swatches) ...[swatch, AppSpacing.s4.hSpace],
          Text(label, style: context.textTheme.bodySmall).flexible(),
        ],
      ),
    );
  }
}

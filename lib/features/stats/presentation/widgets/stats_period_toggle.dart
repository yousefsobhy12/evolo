import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/pill_segmented_button.dart';
import 'package:evolo/features/stats/domain/entities/stats_period.dart';
import 'package:material_ui/material_ui.dart';

/// Switches the statistics between this week and this month.
class StatsPeriodToggle extends StatelessWidget {
  const new({required this.period, required this.onChanged, super.key});

  final StatsPeriod period;
  final ValueChanged<StatsPeriod> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: PillSegmentedButton<StatsPeriod>(
        options: {
          StatsPeriod.week: l10n.statsPeriodWeek,
          StatsPeriod.month: l10n.statsPeriodMonth,
        },
        selected: period,
        onChanged: onChanged,
      ),
    );
  }
}

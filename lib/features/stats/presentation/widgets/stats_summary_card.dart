import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/widgets/stat_summary_card.dart';
import 'package:material_ui/material_ui.dart';

/// The three numbers of the period: completion rate, best streak, total
/// check-ins.
///
/// It takes plain values, not the domain report: the page decides where they
/// come from, and this widget only decides what each number says.
class StatsSummaryCard extends StatelessWidget {
  const new({
    required this.percent,
    required this.bestStreak,
    required this.totalCheckIns,
    super.key,
  });

  /// 0..100. Null means no counted day: shown as a dash.
  final int? percent;

  /// Longest streak of any habit, over all time (not only this period).
  final int bestStreak;

  final int totalCheckIns;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formatters = context.formatters;
    final rate = percent;

    return StatSummaryCard(
      items: [
        StatItem(
          label: l10n.statsCompletionRate,
          value: rate == null ? '—' : formatters.percent(rate / 100),
          valueSemantics: rate == null ? l10n.statsNoCountedDays : null,
        ),
        StatItem(
          label: l10n.statsBestStreak,
          value: formatters.number(bestStreak),
          caption: l10n.statsBestStreakCaption(bestStreak),
        ),
        StatItem(
          label: l10n.statsTotalCheckIns,
          value: formatters.number(totalCheckIns),
        ),
      ],
    );
  }
}

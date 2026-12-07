import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/animated_value.dart';
import 'package:material_ui/material_ui.dart';

/// One number of a [StatSummaryCard].
class StatItem {
  const new({
    required this.label,
    required this.value,
    this.valueSemantics,
    this.caption,
  });

  final String label;

  /// Already formatted for display.
  final String value;

  /// What a screen reader says instead of [value], for example when the value
  /// is a dash.
  final String? valueSemantics;

  /// The line under the value, usually its unit.
  final String? caption;
}

/// A white card with a few large numbers side by side. With a big system font
/// they stack. It brings its own side padding, so it spans the page.
class StatSummaryCard extends StatelessWidget {
  const new({required this.items, super.key});

  final List<StatItem> items;

  // Above this system text scale three columns are too narrow for their
  // labels, so they stack.
  static const double _stackAtTextScale = 1.2;

  @override
  Widget build(BuildContext context) {
    final stats = [for (final item in items) _Stat(item: item)];
    final isStacked =
        MediaQuery.textScalerOf(context).scale(1) > _stackAtTextScale;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.colors.surface,
          borderRadius: BorderRadius.circular(AppRadius.card),
        ),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s16),
          child: isStacked
              ? Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (final (index, stat) in stats.indexed) ...[
                      if (index > 0) AppSpacing.s16.vSpace,
                      stat,
                    ],
                  ],
                )
              : Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    for (final (index, stat) in stats.indexed) ...[
                      if (index > 0) AppSpacing.s12.hSpace,
                      Expanded(child: stat),
                    ],
                  ],
                ),
        ),
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  const new({required this.item});

  final StatItem item;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final secondary = TextStyle(color: colors.textSecondary);
    final caption = item.caption;

    // One spoken item: "Completion rate, 67%".
    return MergeSemantics(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            item.label,
            style: context.textTheme.bodyMedium?.merge(secondary),
          ),
          AppSpacing.s4.vSpace,
          Semantics(
            label: item.valueSemantics,
            excludeSemantics: item.valueSemantics != null,
            child: AnimatedValue(
              value: item.value,
              child: Text(
                item.value,
                // `textAccent`, not `primary`: orange text on white needs the
                // darker orange to reach 4.5:1.
                style: context.textTheme.headlineMedium?.copyWith(
                  color: colors.textAccent,
                ),
              ),
            ),
          ),
          if (caption != null)
            Text(caption, style: context.textTheme.bodySmall?.merge(secondary)),
        ],
      ),
    );
  }
}

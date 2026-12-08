import 'dart:async';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/on_shown_again.dart';
import 'package:evolo/core/widgets/page_header.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/sliver_fade_in.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:evolo/features/stats/domain/entities/stats_report.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_cubit.dart';
import 'package:evolo/features/stats/presentation/cubit/stats_state.dart';
import 'package:evolo/features/stats/presentation/widgets/habit_bars.dart';
import 'package:evolo/features/stats/presentation/widgets/stats_period_toggle.dart';
import 'package:evolo/features/stats/presentation/widgets/stats_summary_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The numbers of this week or this month: a summary, then one bar per habit.
class StatsPage extends StatefulWidget {
  const new({super.key});

  @override
  State<StatsPage> createState() => _StatsPageState();
}

class _StatsPageState extends State<StatsPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The phone can sleep past midnight. When the app comes back, the cubit
    // checks whether "today" moved.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  /// When the app resumes, and when this tab is shown again.
  void _refresh() => context.read<StatsCubit>().refreshToday();

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return OnShownAgain(
      onShownAgain: _refresh,
      child: PageStatusBar(
        child: Scaffold(
          body: SafeArea(
            bottom: false,
            child: MaxContentWidth(
              child: BlocBuilder<StatsCubit, StatsState>(
                builder: (context, state) => CustomScrollView(
                  slivers: [
                    SliverToBoxAdapter(
                      child: PageHeader(title: context.l10n.statsTitle),
                    ),
                    // With no habit there is nothing to switch between.
                    if (!state.isEmpty)
                      SliverToBoxAdapter(
                        child: StatsPeriodToggle(
                          period: state.period,
                          onChanged: context.read<StatsCubit>().selectPeriod,
                        ),
                      ),
                    SliverFadeIn(child: _content(context, state)),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// Exactly one of the four states. Always a sliver.
  Widget _content(BuildContext context, StatsState state) {
    final l10n = context.l10n;

    switch (state.status) {
      case StatsStatus.loading:
        return const _Loading(key: ValueKey(StatsStatus.loading));
      case StatsStatus.failure:
        return SliverStateMessage(
          key: const ValueKey(StatsStatus.failure),
          icon: Icons.error_outline,
          iconColor: context.colorScheme.error,
          title: l10n.loadErrorTitle,
          message: l10n.loadErrorMessage,
          action: FilledButton(
            onPressed: context.read<StatsCubit>().retry,
            child: Text(l10n.retry),
          ),
        );
      case StatsStatus.success:
        final report = state.report;
        // A success state always carries a report. This is for the type.
        if (report == null) return const _Loading();
        if (state.isEmpty) {
          return SliverStateMessage(
            key: const ValueKey((StatsStatus.success, true)),
            icon: Icons.bar_chart,
            title: l10n.emptyNoHabitsTitle,
            message: l10n.emptyNoHabitsMessage,
            action: FilledButton(
              onPressed: () => unawaited(context.push(AppRoutes.newHabit)),
              child: Text(l10n.emptyNoHabitsAction),
            ),
          );
        }
        return _Report(
          key: const ValueKey((StatsStatus.success, false)),
          report: report,
        );
    }
  }
}

class _Loading extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return SliverToBoxAdapter(
      child: LoadingSkeleton(
        semanticsLabel: context.l10n.loading,
        child: Padding(
          padding: EdgeInsetsDirectional.only(
            start: AppSpacing.screen,
            end: AppSpacing.screen,
            top: AppSpacing.s16,
            // The SafeArea leaves the bottom open. The page scrolls behind
            // the bottom bar, and this lets the skeleton's end rise above it.
            bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // The summary card.
              const SkeletonBox(
                height: 120,
                borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
              ),
              AppSpacing.s24.vSpace,
              // The "By habit" heading and one bar per habit.
              const SkeletonBox(width: 100, height: 20),
              AppSpacing.s12.vSpace,
              for (var i = 0; i < 3; i++) ...[
                const _BarRowSkeleton(),
                if (i < 2) AppSpacing.s12.vSpace,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// One bar row while it loads: the name, the bar, and the percent.
class _BarRowSkeleton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SkeletonBox(width: 64, height: 14),
        AppSpacing.s8.hSpace,
        const SkeletonBox(
          height: 14,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
        ).expanded(),
        AppSpacing.s8.hSpace,
        const SkeletonBox(width: 32, height: 14),
      ],
    );
  }
}

/// The summary card, then the bars. Turns the domain report into the plain
/// values the widgets take.
class _Report extends StatelessWidget {
  const new({required this.report, super.key});

  final StatsReport report;

  @override
  Widget build(BuildContext context) {
    return SliverPadding(
      padding: EdgeInsetsDirectional.only(
        top: AppSpacing.s16,
        // The SafeArea leaves the bottom open. The page scrolls behind the
        // bottom bar, and this lets its end rise above it.
        bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            StatsSummaryCard(
              percent: report.rate.percent,
              bestStreak: report.bestStreak,
              totalCheckIns: report.totalCheckIns,
            ),
            AppSpacing.s24.vSpace,
            Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.screen,
              ),
              child: Semantics(
                header: true,
                child: Text(
                  context.l10n.statsByHabitHeading,
                  style: context.textTheme.titleLarge,
                ),
              ),
            ),
            AppSpacing.s12.vSpace,
            HabitBars(
              bars: [
                for (final stats in report.habits)
                  HabitBarData(
                    name: stats.habit.name,
                    percent: stats.rate.percent,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

import 'dart:async';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/core/widgets/circle_icon_button.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/on_shown_again.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/stat_summary_card.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/streak_status.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:evolo/features/habits/presentation/utils/schedule_summary.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_day_summary.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_heatmap_legend.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_icon_tile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// One habit: what it is, its streak, and its history. Which habit depends on
/// the `HabitDetailsCubit` given above it. The page only draws the state and
/// reports taps.
class HabitDetailsPage extends StatefulWidget {
  const new({super.key});

  @override
  State<HabitDetailsPage> createState() => _HabitDetailsPageState();
}

class _HabitDetailsPageState extends State<HabitDetailsPage> {
  late final AppLifecycleListener _lifecycle;

  /// The habit was on screen and then disappeared: the page has to close.
  bool _wasDeleted = false;

  @override
  void initState() {
    super.initState();
    // The phone can sleep past midnight. When the app comes back, the cubit
    // checks whether "today" moved.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  /// When the app resumes, and when the edit page above this one is closed.
  void _refresh() => context.read<HabitDetailsCubit>().refreshToday();

  void _onShownAgain() {
    _refresh();
    _closeIfDeleted();
  }

  /// Closes only while this page is the top one. The habit is usually deleted
  /// from the edit page, and the database can report it while that page is
  /// still above: popping then would close the wrong page. [_onShownAgain]
  /// tries again once this one is on top.
  void _closeIfDeleted() {
    if (!_wasDeleted) return;
    if (!(ModalRoute.of(context)?.isCurrent ?? false)) return;
    _wasDeleted = false;
    _leave(context);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<HabitDetailsCubit, HabitDetailsState>(
      listenWhen: _isDeletion,
      listener: (context, state) {
        _wasDeleted = true;
        _closeIfDeleted();
      },
      child: OnShownAgain(
        onShownAgain: _onShownAgain,
        child: PageStatusBar(
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: MaxContentWidth(
                child: BlocBuilder<HabitDetailsCubit, HabitDetailsState>(
                  // A deleted habit stays drawn while the page closes, so
                  // "This habit is gone" does not flash on the way out.
                  buildWhen: (previous, current) =>
                      !_isDeletion(previous, current),
                  // The top bar stays in every state, so the page can always
                  // be left.
                  builder: (context, state) => Column(
                    children: [
                      _TopBar(habit: state.habit),
                      AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : AppMotion.select,
                        // The default layout centres its child, which left
                        // the loaded content floating mid-page. Expanding
                        // the stack lets each state fill the space under
                        // the top bar and start at the top; the message
                        // states centre themselves inside it.
                        layoutBuilder: (currentChild, previousChildren) =>
                            Stack(
                              fit: StackFit.expand,
                              children: [...previousChildren, ?currentChild],
                            ),
                        child: _content(context, state),
                      ).expanded(),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A habit that was shown is gone. An address that never matched a habit
  /// goes from loading to not found, and stays to say so.
  bool _isDeletion(HabitDetailsState previous, HabitDetailsState current) =>
      previous.status == HabitDetailsStatus.success &&
      current.status == HabitDetailsStatus.notFound;

  /// Exactly one of the four states.
  Widget _content(BuildContext context, HabitDetailsState state) {
    final l10n = context.l10n;

    switch (state.status) {
      case HabitDetailsStatus.loading:
        return const _Loading(key: ValueKey(HabitDetailsStatus.loading));
      case HabitDetailsStatus.failure:
        return StateMessage(
          key: const ValueKey(HabitDetailsStatus.failure),
          icon: Icons.error_outline,
          iconColor: context.colorScheme.error,
          title: l10n.loadErrorTitle,
          message: l10n.loadErrorMessage,
          action: FilledButton(
            onPressed: context.read<HabitDetailsCubit>().retry,
            child: Text(l10n.retry),
          ),
        );
      case HabitDetailsStatus.notFound:
        return StateMessage(
          key: const ValueKey(HabitDetailsStatus.notFound),
          icon: Icons.search_off,
          title: l10n.habitNotFoundTitle,
          message: l10n.habitNotFoundMessage,
          action: FilledButton(
            onPressed: () => _leave(context),
            child: Text(l10n.goBack),
          ),
        );
      case HabitDetailsStatus.success:
        final habit = state.habit;
        final history = state.history;
        final selected = state.selectedDay;
        // A success state always carries these. This is for the types.
        if (habit == null || history == null || selected == null) {
          return const _Loading();
        }
        return _Details(
          key: const ValueKey(HabitDetailsStatus.success),
          habit: habit,
          history: history,
          selected: selected,
          pickedDay: state.pickedDay,
          previousDay: state.previousDay,
          nextDay: state.nextDay,
        );
    }
  }
}

/// Back to where the user came from, or home when the page was opened
/// directly.
void _leave(BuildContext context) {
  if (context.canPop()) {
    context.pop();
  } else {
    context.go(AppRoutes.today);
  }
}

/// Back at the start, edit at the end.
class _TopBar extends StatelessWidget {
  const new({required this.habit});

  /// Null while there is nothing to edit.
  final Habit? habit;

  @override
  Widget build(BuildContext context) {
    final id = habit?.id;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
        vertical: AppSpacing.s16,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          CircleIconButton(
            // Mirrors by itself in Arabic.
            icon: Icons.arrow_back,
            tooltip: MaterialLocalizations.of(context).backButtonTooltip,
            onPressed: () => _leave(context),
            size: CircleIconButton.minSize,
            iconSize: 20,
          ),
          if (id != null)
            CircleIconButton(
              icon: Icons.edit_outlined,
              tooltip: context.l10n.editHabitTitle,
              onPressed: () => unawaited(context.push(AppRoutes.editHabit(id))),
              size: CircleIconButton.minSize,
              iconSize: 20,
            ),
        ],
      ),
    );
  }
}

/// The page while its habit loads: grey shapes that echo the identity row,
/// the streak card, and the history grid. Scrollable, so a short screen
/// never overflows.
class _Loading extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return LoadingSkeleton(
      semanticsLabel: context.l10n.loading,
      child: SingleChildScrollView(
        padding: const EdgeInsetsDirectional.symmetric(
          horizontal: AppSpacing.screen,
          vertical: AppSpacing.s16,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // The icon tile, the name, and the schedule line.
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const SkeletonBox(width: 48, height: 48),
                AppSpacing.s16.hSpace,
                Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const SkeletonBox(width: 180, height: 20),
                    AppSpacing.s8.vSpace,
                    const SkeletonBox(width: 130, height: 14),
                  ],
                ).expanded(),
              ],
            ),
            AppSpacing.s24.vSpace,
            // The streak card.
            const SkeletonBox(
              height: 96,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
            ),
            AppSpacing.s24.vSpace,
            // The history heading and grid.
            const SkeletonBox(width: 120, height: 20),
            AppSpacing.s12.vSpace,
            const SkeletonBox(
              height: 160,
              borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
            ),
          ],
        ),
      ),
    );
  }
}

/// The scrolling content of a loaded habit.
class _Details extends StatelessWidget {
  const new({
    required this.habit,
    required this.history,
    required this.selected,
    required this.pickedDay,
    required this.previousDay,
    required this.nextDay,
    super.key,
  });

  final Habit habit;
  final HabitHistory history;

  /// The day described under the grid: the picked one, or today.
  final HabitHistoryDay selected;

  /// The day pressed in the grid, if any. Only this one gets the selection
  /// outline: today already has its own.
  final CalendarDay? pickedDay;

  /// The pickable day before / after the described one, for the screen
  /// reader actions on the grid. Null at the ends of the grid.
  final CalendarDay? previousDay;
  final CalendarDay? nextDay;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: EdgeInsetsDirectional.only(
        // The SafeArea leaves the bottom open: the content scrolls behind the
        // system navigation area, and this lets its end rise above it.
        bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Identity(habit: habit),
          AppSpacing.s24.vSpace,
          _StreakCard(streak: history.streak),
          AppSpacing.s24.vSpace,
          _History(
            habit: habit,
            history: history,
            selected: selected,
            pickedDay: pickedDay,
            previousDay: previousDay,
            nextDay: nextDay,
          ),
        ],
      ),
    );
  }
}

/// The icon, the name, when it is due and its goal.
class _Identity extends StatelessWidget {
  const new({required this.habit});

  final Habit habit;

  @override
  Widget build(BuildContext context) {
    final caption = context.textTheme.bodyMedium?.copyWith(
      color: context.colors.textSecondary,
    );

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          HabitIconTile(
            iconKey: habit.iconKey,
            color: habit.color,
            heroTag: HabitIconTile.heroTagFor(habit.id),
          ),
          AppSpacing.s16.hSpace,
          Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // No maxLines: this is the one place to read a long name whole.
              Semantics(
                header: true,
                child: Text(
                  habit.name,
                  style: context.textTheme.headlineMedium,
                ),
              ),
              AppSpacing.s4.vSpace,
              Text(
                scheduleSummary(context, habit.schedule.days),
                style: caption,
              ),
              Text(
                context.formatters.digits(
                  context.l10n.habitTargetSummary(habit.dailyTarget),
                ),
                style: caption,
              ),
            ],
          ).expanded(),
        ],
      ),
    );
  }
}

/// Current streak, longest streak and freezes in stock.
class _StreakCard extends StatelessWidget {
  const new({required this.streak});

  final StreakStatus streak;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final formatters = context.formatters;

    return StatSummaryCard(
      items: [
        StatItem(
          label: l10n.detailsCurrentStreak,
          value: formatters.number(streak.current),
          caption: l10n.detailsDaysCaption(streak.current),
        ),
        StatItem(
          label: l10n.detailsLongestStreak,
          value: formatters.number(streak.longest),
          caption: l10n.detailsDaysCaption(streak.longest),
        ),
        StatItem(
          label: l10n.detailsFreezes,
          value: formatters.number(streak.freezesAvailable),
          caption: l10n.detailsFreezesCaption,
        ),
      ],
    );
  }
}

/// The heatmap card: the grid, the picked day, and the legend.
class _History extends StatelessWidget {
  const new({
    required this.habit,
    required this.history,
    required this.selected,
    required this.pickedDay,
    required this.previousDay,
    required this.nextDay,
  });

  final Habit habit;
  final HabitHistory history;
  final HabitHistoryDay selected;
  final CalendarDay? pickedDay;

  /// The pickable day before / after the described one, for the screen
  /// reader actions on the grid. Null at the ends of the grid.
  final CalendarDay? previousDay;
  final CalendarDay? nextDay;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    // Nothing has been judged yet, apart from rest days and an open today.
    final hasNoHistory = const [
      HabitDayStatus.completed,
      HabitDayStatus.partial,
      HabitDayStatus.missed,
      HabitDayStatus.frozen,
    ].every((status) => history.countOf(status) == 0);
    // The goal may have been lowered to 1 after partial days were recorded.
    final showPartial =
        habit.dailyTarget > 1 || history.countOf(HabitDayStatus.partial) > 0;
    // Today is always in the last week.
    final today = history.weeks.last.firstWhere((d) => d.isToday).day;

    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(
              l10n.detailsHistoryHeading,
              style: context.textTheme.titleMedium,
            ),
          ),
          AppSpacing.s12.vSpace,
          DecoratedBox(
            decoration: BoxDecoration(
              color: colors.surface,
              borderRadius: BorderRadius.circular(AppRadius.card),
            ),
            child: Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.s12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  if (hasNoHistory) ...[
                    Text(
                      l10n.detailsNoHistory,
                      style: context.textTheme.bodyMedium?.copyWith(
                        color: colors.textSecondary,
                      ),
                    ),
                    AppSpacing.s12.vSpace,
                  ],
                  HabitHeatmap(
                    history: history,
                    selectedDay: pickedDay,
                    onSelectDay: context.read<HabitDetailsCubit>().selectDay,
                    previousDay: previousDay,
                    nextDay: nextDay,
                  ),
                  AppSpacing.s16.vSpace,
                  HabitDaySummary(
                    day: selected,
                    showYear: selected.day.year != today.year,
                  ),
                  AppSpacing.s16.vSpace,
                  HabitHeatmapLegend(showPartial: showPartial),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

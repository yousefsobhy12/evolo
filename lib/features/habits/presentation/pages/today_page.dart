import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/on_shown_again.dart';
import 'package:evolo/core/widgets/page_header.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/sliver_fade_in.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:evolo/features/habits/presentation/cubit/today_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/today_state.dart';
import 'package:evolo/features/habits/presentation/utils/greeting.dart';
import 'package:evolo/features/habits/presentation/widgets/day_strip.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_timeline_row.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class TodayPage extends StatefulWidget {
  const new({
    this.now = DateTime.now,
    this.userName,
    this.reminderCard,
    super.key,
  });

  /// The clock behind the greeting. Tests pass a fixed one.
  final DateTime Function() now;

  /// What the greeting calls the user, or null. The router fills it from the
  /// preferences, so this page knows nothing about them.
  final String? userName;

  /// Shown between the day strip and the list. The router fills it, so this
  /// page knows nothing about the reminders feature.
  final Widget? reminderCard;

  @override
  State<TodayPage> createState() => _TodayPageState();
}

class _TodayPageState extends State<TodayPage> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The phone can sleep past midnight. When the app comes back, the cubit
    // checks whether "today" moved.
    _lifecycle = AppLifecycleListener(onResume: _refresh);
  }

  /// When the app resumes, and when this tab is shown again.
  void _refresh() {
    context.read<TodayCubit>().refreshToday();
    // The greeting may be out of date even when the day is the same, and then
    // the cubit emits nothing.
    setState(() {});
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final cubit = context.read<TodayCubit>();

    return BlocListener<TodayCubit, TodayState>(
      listenWhen: (previous, current) =>
          current.actionFailure != null &&
          previous.actionFailure != current.actionFailure,
      listener: (context, state) {
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(l10n.actionErrorMessage)));
        // Shown once, so clear it. Otherwise the same failure would not
        // trigger the listener again next time.
        cubit.dismissActionFailure();
      },
      child: OnShownAgain(
        onShownAgain: _refresh,
        child: PageStatusBar(
          child: Scaffold(
            body: SafeArea(
              bottom: false,
              child: MaxContentWidth(
                child: BlocBuilder<TodayCubit, TodayState>(
                  // One scroll view for the whole page: the header and the
                  // strip leave the screen together with the list.
                  builder: (context, state) => CustomScrollView(
                    slivers: [
                      SliverToBoxAdapter(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            _Header(
                              state: state,
                              now: widget.now(),
                              userName: widget.userName,
                            ),
                            DayStrip(
                              days: state.days,
                              canGoPrevious: state.canGoPrevious,
                              canGoNext: state.canGoNext,
                              onSelectDay: cubit.selectDay,
                              onPrevious: cubit.previousWeek,
                              onNext: cubit.nextWeek,
                            ),
                            if (state.selectedDay != state.today)
                              Align(
                                alignment: AlignmentDirectional.centerEnd,
                                child: TextButton(
                                  onPressed: cubit.goToToday,
                                  style: TextButton.styleFrom(
                                    foregroundColor: colors.textAccent,
                                    minimumSize: const Size(48, 48),
                                  ),
                                  child: Text(l10n.backToToday),
                                ).paddingSymmetric(horizontal: AppSpacing.s12),
                              ),
                            AppSpacing.s16.vSpace,
                            ?widget.reminderCard,
                          ],
                        ),
                      ),
                      SliverFadeIn(
                        child: _Content(
                          key: ValueKey((state.status, state.emptyReason)),
                          state: state,
                        ),
                      ),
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
}

/// The greeting and the date of the day being shown.
class _Header extends StatelessWidget {
  const new({required this.state, required this.now, this.userName});

  final TodayState state;
  final DateTime now;
  final String? userName;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final greeting = switch (Greeting.at(now)) {
      Greeting.morning => l10n.greetingMorning,
      Greeting.afternoon => l10n.greetingAfternoon,
      Greeting.evening => l10n.greetingEvening,
    };
    final name = userName;

    return PageHeader(
      // The name is what the user typed: it is isolated so its own direction
      // does not move the punctuation, and it never goes through `digits()`.
      title: name == null
          ? greeting
          : l10n.greetingWithName(greeting, name.isolated),
      // The selected day, not always today: the strip has no month title, so
      // this line is what tells which month is on screen.
      subtitle: context.formatters.fullDate(state.selectedDay.toDateTime()),
    );
  }
}

/// Below the strip: exactly one of the four states. Always a sliver.
class _Content extends StatelessWidget {
  const new({required this.state, super.key});

  final TodayState state;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<TodayCubit>();

    switch (state.status) {
      case TodayStatus.loading:
        return SliverToBoxAdapter(
          child: LoadingSkeleton(
            semanticsLabel: l10n.loading,
            child: Padding(
              padding: const EdgeInsetsDirectional.only(
                start: AppSpacing.screen,
                end: AppSpacing.screen,
                top: AppSpacing.s4,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // The "Daily routine" heading.
                  const SkeletonBox(width: 140, height: 24),
                  AppSpacing.s16.vSpace,
                  for (var i = 0; i < 3; i++) ...[
                    const _HabitRowSkeleton(),
                    if (i < 2) AppSpacing.taskCardGap.vSpace,
                  ],
                ],
              ),
            ),
          ),
        );
      case TodayStatus.failure:
        return SliverStateMessage(
          icon: Icons.error_outline,
          iconColor: context.colorScheme.error,
          title: l10n.loadErrorTitle,
          message: l10n.loadErrorMessage,
          action: FilledButton(onPressed: cubit.retry, child: Text(l10n.retry)),
        );
      case TodayStatus.success:
        return switch (state.emptyReason) {
          TodayEmptyReason.noHabits => SliverStateMessage(
            icon: Icons.check_circle_outline,
            title: l10n.emptyNoHabitsTitle,
            message: l10n.emptyNoHabitsMessage,
            action: FilledButton(
              onPressed: () => context.push(AppRoutes.newHabit),
              child: Text(l10n.emptyNoHabitsAction),
            ),
          ),
          TodayEmptyReason.nothingDue => SliverStateMessage(
            icon: Icons.bedtime_outlined,
            title: l10n.emptyNothingDueTitle,
            message: l10n.emptyNothingDueMessage,
            // Without a list there is no heading, and this is the way to the
            // habits of the other days.
            action: FilledButton(
              onPressed: () => context.go(AppRoutes.allHabits),
              child: Text(l10n.seeAll),
            ),
          ),
          null => _HabitList(state: state),
        };
    }
  }
}

/// One habit row while it loads: the check circle and the card it opens.
/// The card is a single grey block; its lines are implied by the block.
class _HabitRowSkeleton extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        const SkeletonBox(
          width: 48,
          height: 48,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.pill)),
        ),
        AppSpacing.s8.hSpace,
        const SkeletonBox(
          height: 72,
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.card)),
        ).expanded(),
      ],
    );
  }
}

/// "Daily routine" with the way to every habit at the end of the line.
class _ListHeading extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return Padding(
      padding: const EdgeInsetsDirectional.only(bottom: AppSpacing.s4),
      // A Wrap: with a big font the button drops to its own line.
      child: SizedBox(
        width: double.infinity,
        child: Wrap(
          alignment: WrapAlignment.spaceBetween,
          crossAxisAlignment: WrapCrossAlignment.center,
          spacing: AppSpacing.s8,
          children: [
            Semantics(
              header: true,
              child: Text(
                l10n.todayDailyRoutine,
                style: context.textTheme.headlineMedium,
              ),
            ),
            TextButton(
              onPressed: () => context.go(AppRoutes.allHabits),
              style: TextButton.styleFrom(
                foregroundColor: context.colors.textAccent,
                minimumSize: const Size(48, 48),
              ),
              child: Text(l10n.seeAll),
            ),
          ],
        ),
      ),
    );
  }
}

class _HabitList extends StatefulWidget {
  const new({required this.state});

  final TodayState state;

  @override
  State<_HabitList> createState() => _HabitListState();
}

class _HabitListState extends State<_HabitList>
    with SingleTickerProviderStateMixin {
  /// One controller for the whole list: each row fades in on its own
  /// interval of it, so there are no timers and no per-row controllers.
  late final AnimationController _controller = AnimationController(vsync: this);

  /// The entrance plays once, when the list first appears. Later rebuilds
  /// (a completion, a week change) show the rows at once.
  bool _played = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (_played) return;
    _played = true;
    final count = widget.state.items.length;
    _controller.duration =
        AppMotion.reveal +
        Duration(milliseconds: 40 * (count > 0 ? count - 1 : 0));
    if (MediaQuery.disableAnimationsOf(context)) {
      _controller.value = 1;
    } else {
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  /// Row [index] (0-based over the habits) fades in and rises a little,
  /// starting 40ms after the row above it.
  Widget _staggered(int index, Widget child) {
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        final total = _controller.duration!.inMilliseconds;
        final start = (index * 40) / total;
        final end = start + AppMotion.reveal.inMilliseconds / total;
        final t = Interval(start, end).transform(_controller.value);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 8 * (1 - t)),
            child: child,
          ),
        );
      },
      child: child,
    );
  }

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<TodayCubit>();
    final items = widget.state.items;

    return SliverPadding(
      padding: EdgeInsetsDirectional.only(
        start: AppSpacing.screen,
        end: AppSpacing.screen,
        // The SafeArea leaves the bottom open. The list scrolls behind the
        // bottom bar, and this lets its last card rise above it.
        bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom,
      ),
      sliver: SliverList.builder(
        // Index 0 is the section heading, the habits come after it.
        itemCount: items.length + 1,
        itemBuilder: (context, index) {
          if (index == 0) {
            return const _ListHeading();
          }
          final item = items[index - 1];
          // No separators: each row owns the gap under it, so the timeline
          // has no holes.
          return _staggered(
            index - 1,
            HabitTimelineRow(
              key: ValueKey(item.habit.id),
              item: item,
              isFirst: index == 1,
              isLast: index == items.length,
              onTap: () => cubit.tapCheck(item),
              onDecrement: () => cubit.decrement(item),
              onOpen: () => context.push(AppRoutes.habitDetails(item.habit.id)),
            ),
          );
        },
      ),
    );
  }
}

import 'dart:async';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/page_header.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/sliver_fade_in.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_cubit.dart';
import 'package:evolo/features/habits/presentation/cubit/all_habits_state.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_summary_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Every habit, whatever its days are, so any of them can be opened at any
/// time. Today only lists what is due on the selected day.
class AllHabitsPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return PageStatusBar(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: MaxContentWidth(
            child: CustomScrollView(
              slivers: [
                SliverToBoxAdapter(
                  child: PageHeader(title: context.l10n.allHabitsTitle),
                ),
                BlocBuilder<AllHabitsCubit, AllHabitsState>(
                  builder: (context, state) =>
                      SliverFadeIn(child: _content(context, state)),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  /// Exactly one of the four states. Always a sliver.
  Widget _content(BuildContext context, AllHabitsState state) {
    final l10n = context.l10n;

    switch (state.status) {
      case AllHabitsStatus.loading:
        return SliverToBoxAdapter(
          key: const ValueKey(AllHabitsStatus.loading),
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
                  // One grey card per habit, at the card's own height.
                  for (var i = 0; i < 3; i++) ...[
                    const SkeletonBox(
                      height: 72,
                      borderRadius: BorderRadius.all(
                        Radius.circular(AppRadius.card),
                      ),
                    ),
                    if (i < 2) AppSpacing.taskCardGap.vSpace,
                  ],
                ],
              ),
            ),
          ),
        );
      case AllHabitsStatus.failure:
        return SliverStateMessage(
          key: const ValueKey(AllHabitsStatus.failure),
          icon: Icons.error_outline,
          iconColor: context.colorScheme.error,
          title: l10n.loadErrorTitle,
          message: l10n.loadErrorMessage,
          action: FilledButton(
            onPressed: context.read<AllHabitsCubit>().retry,
            child: Text(l10n.retry),
          ),
        );
      case AllHabitsStatus.success:
        final habits = state.habits;
        if (habits.isEmpty) {
          return SliverStateMessage(
            key: const ValueKey((AllHabitsStatus.success, true)),
            icon: Icons.check_circle_outline,
            title: l10n.emptyNoHabitsTitle,
            message: l10n.emptyNoHabitsMessage,
            action: FilledButton(
              onPressed: () => unawaited(context.push(AppRoutes.newHabit)),
              child: Text(l10n.emptyNoHabitsAction),
            ),
          );
        }
        return SliverPadding(
          key: const ValueKey((AllHabitsStatus.success, false)),
          padding: EdgeInsetsDirectional.only(
            start: AppSpacing.screen,
            end: AppSpacing.screen,
            // The SafeArea leaves the bottom open. The list scrolls behind
            // the bottom bar, and this lets its last card rise above it.
            bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom,
          ),
          sliver: SliverList.separated(
            itemCount: habits.length,
            separatorBuilder: (_, _) => AppSpacing.taskCardGap.vSpace,
            itemBuilder: (context, index) {
              final habit = habits[index];
              return HabitSummaryCard(
                key: ValueKey(habit.id),
                habit: habit,
                onPressed: () =>
                    unawaited(context.push(AppRoutes.habitDetails(habit.id))),
              );
            },
          ),
        );
    }
  }
}

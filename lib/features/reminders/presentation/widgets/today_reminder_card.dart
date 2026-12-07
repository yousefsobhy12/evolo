import 'dart:async';

import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_prompt.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:evolo/features/reminders/presentation/widgets/reminder_card.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The [ReminderCard] as it lives on Today: it takes no room at all when
/// there is nothing to say. Needs a [ReminderPromptCubit] above it.
class TodayReminderCard extends StatefulWidget {
  const new({super.key});

  static const Duration revealDuration = Duration(milliseconds: 250);

  @override
  State<TodayReminderCard> createState() => _TodayReminderCardState();
}

class _TodayReminderCardState extends State<TodayReminderCard> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The permissions change in the system settings, outside the app.
    _lifecycle = AppLifecycleListener(
      onResume: () => unawaited(context.read<ReminderPromptCubit>().refresh()),
    );
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final content = BlocBuilder<ReminderPromptCubit, ReminderPrompt>(
      builder: (context, prompt) {
        final card = _card(context, prompt);
        if (card == null) return const SizedBox(width: double.infinity);
        return Padding(
          padding: const EdgeInsetsDirectional.fromSTEB(
            AppSpacing.screen,
            0,
            AppSpacing.screen,
            AppSpacing.s16,
          ),
          child: card,
        );
      },
    );

    // With Reduce Motion the card simply appears: no animation widget at all.
    if (MediaQuery.disableAnimationsOf(context)) return content;
    return AnimatedSize(
      duration: TodayReminderCard.revealDuration,
      curve: Curves.easeOutCubic,
      alignment: AlignmentDirectional.topStart,
      child: content,
    );
  }

  Widget? _card(BuildContext context, ReminderPrompt prompt) {
    final l10n = context.l10n;
    final cubit = context.read<ReminderPromptCubit>();

    return switch (prompt) {
      ReminderPrompt.none => null,
      ReminderPrompt.notificationsOff => ReminderCard(
        title: l10n.reminderOffTitle,
        message: l10n.reminderOffMessage,
        actionLabel: l10n.reminderOpenSettings,
        onAction: () => unawaited(cubit.openSettings()),
      ),
      ReminderPrompt.inexact => ReminderCard(
        title: l10n.reminderLateTitle,
        message: l10n.reminderLateMessage,
        actionLabel: l10n.reminderLateAction,
        onAction: () => unawaited(cubit.openSettings()),
      ),
      ReminderPrompt.setUp => ReminderCard(
        title: l10n.reminderCardTitle,
        message: l10n.reminderCardMessage,
        actionLabel: l10n.reminderCardAction,
        onAction: () => context.go(AppRoutes.allHabits),
        dismissLabel: l10n.reminderCardDismiss,
        onDismiss: () => unawaited(cubit.dismissSetUp()),
      ),
      // Like the permission warnings, this cannot be closed: the
      // reminders may not fire until the sync works again.
      ReminderPrompt.syncFailed => ReminderCard(
        title: l10n.reminderSyncFailedTitle,
        message: l10n.reminderSyncFailedMessage,
        actionLabel: l10n.retry,
        onAction: cubit.retrySync,
      ),
    };
  }
}

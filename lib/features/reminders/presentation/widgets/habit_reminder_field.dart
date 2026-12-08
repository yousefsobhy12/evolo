import 'dart:async';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_permission_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The reminder part of the habit form: a switch, the time when it is on, and
/// a warning when notifications are not allowed. It needs a
/// [ReminderPermissionCubit] above it and knows nothing about the form's own
/// cubit.
class HabitReminderField extends StatefulWidget {
  const new({
    required this.time,
    required this.enabled,
    required this.onToggled,
    required this.onTimeChanged,
    super.key,
  });

  /// Null means the reminder is off.
  final ReminderTime? time;
  final bool enabled;
  final ValueChanged<bool> onToggled;
  final ValueChanged<ReminderTime> onTimeChanged;

  static const Duration revealDuration = Duration(milliseconds: 250);

  @override
  State<HabitReminderField> createState() => _HabitReminderFieldState();
}

class _HabitReminderFieldState extends State<HabitReminderField> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    // The user may come back from the system settings with a new answer.
    _lifecycle = AppLifecycleListener(onResume: _check);
    // Editing a habit that already reminds: read, but do not ask.
    _check();
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  void _check() {
    if (widget.time == null) return;
    unawaited(context.read<ReminderPermissionCubit>().check());
  }

  void _toggle(bool enabled) {
    FocusManager.instance.primaryFocus?.unfocus();
    widget.onToggled(enabled);
    // Asked here, at the moment the reason for it is clear.
    if (enabled) unawaited(context.read<ReminderPermissionCubit>().request());
  }

  Future<void> _pickTime(ReminderTime current) async {
    FocusManager.instance.primaryFocus?.unfocus();
    // The stock picker formats its digits from MaterialLocalizations, which
    // follows the locale alone: plain 'ar' gives Latin digits whatever the
    // digit style setting says. Handing it 'ar_EG' is the one clean way to
    // get Arabic-Indic digits (and typed input still parses, the picker
    // reads localized numbers back). Everything else stays stock.
    final arabicIndic =
        context.formatters.digitStyle == DigitStyle.arabicIndic &&
        Localizations.localeOf(context).languageCode == 'ar';
    final picked = await showTimePicker(
      context: context,
      initialTime: TimeOfDay(hour: current.hour, minute: current.minute),
      builder: arabicIndic
          ? (context, child) => Localizations.override(
              context: context,
              locale: const Locale('ar', 'EG'),
              child: child,
            )
          : null,
    );
    if (picked == null || !mounted) return;
    widget.onTimeChanged(ReminderTime(picked.hour, picked.minute));
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final time = widget.time;

    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SwitchListTile(
          title: Text(l10n.reminderSwitch),
          value: time != null,
          onChanged: widget.enabled ? _toggle : null,
        ),
        if (time != null) ...[
          ListTile(
            enabled: widget.enabled,
            leading: const Icon(Icons.schedule),
            title: Text(l10n.reminderTimeLabel),
            subtitle: Text(
              // The date is a placeholder: only the time is shown.
              context.formatters.time(
                DateTime(2000, 1, 1, time.hour, time.minute),
              ),
              style: context.textTheme.titleMedium,
            ),
            onTap: () => unawaited(_pickTime(time)),
          ),
          BlocBuilder<ReminderPermissionCubit, ReminderPermission>(
            builder: (context, permission) => switch (permission) {
              ReminderPermission.denied => const _DeniedWarning(),
              ReminderPermission.checkFailed => const _CheckFailedHint(),
              ReminderPermission.allowed ||
              ReminderPermission.unknown => const SizedBox.shrink(),
            },
          ),
        ],
      ],
    );

    return Material(
      color: context.colors.surface,
      borderRadius: BorderRadius.circular(AppRadius.input),
      clipBehavior: Clip.antiAlias,
      // With Reduce Motion the rows simply appear: no animation widget at all.
      child: MediaQuery.disableAnimationsOf(context)
          ? content
          : AnimatedSize(
              duration: HabitReminderField.revealDuration,
              curve: Curves.easeOutCubic,
              alignment: AlignmentDirectional.topStart,
              child: content,
            ),
    );
  }
}

/// A neutral hint, not an error: reading the permission failed, so the
/// reminder is saved but may never fire. There is nothing for the user to
/// fix in the settings — the next check (app resume, toggling the switch)
/// reads it again.
class _CheckFailedHint extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      child: Semantics(
        liveRegion: true,
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(Icons.info_outline, size: 20, color: colors.textSecondary),
            AppSpacing.s8.hSpace,
            Text(
              l10n.reminderPermissionCheckFailed,
              style: context.textTheme.bodySmall?.copyWith(
                color: colors.textSecondary,
              ),
            ).expanded(),
          ],
        ),
      ),
    );
  }
}

class _DeniedWarning extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        AppSpacing.s16,
        AppSpacing.s8,
        AppSpacing.s16,
        AppSpacing.s8,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Semantics(
            liveRegion: true,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Icon(
                  Icons.notifications_off_outlined,
                  size: 20,
                  color: colors.error,
                ),
                AppSpacing.s8.hSpace,
                Text(
                  l10n.reminderPermissionDenied,
                  style: context.textTheme.bodySmall,
                ).expanded(),
              ],
            ),
          ),
          TextButton(
            onPressed: () => unawaited(
              context.read<ReminderPermissionCubit>().openSettings(),
            ),
            style: TextButton.styleFrom(
              foregroundColor: colors.textAccent,
              minimumSize: const Size(48, 48),
            ),
            child: Text(l10n.reminderOpenSettings),
          ),
        ],
      ),
    );
  }
}

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:material_ui/material_ui.dart';

/// The warm card that invites the user to set a reminder.
///
/// It takes its texts as parameters, so it stays a plain widget with no
/// knowledge of l10n or of where it is mounted.
class ReminderCard extends StatelessWidget {
  const new({
    required this.title,
    required this.message,
    required this.actionLabel,
    required this.onAction,
    this.dismissLabel,
    this.onDismiss,
    super.key,
  }) : assert(
         (dismissLabel == null) == (onDismiss == null),
         'A dismiss button needs both its label and its callback',
       );

  final String title;
  final String message;
  final String actionLabel;
  final VoidCallback onAction;

  /// A quiet second button. Null for a card that cannot be closed.
  final String? dismissLabel;
  final VoidCallback? onDismiss;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return Material(
      color: colors.reminderCard,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.reminder),
      ),
      child: ConstrainedBox(
        // ~148 from the design; grows with a big system font.
        constraints: const BoxConstraints(minHeight: 148),
        child: Padding(
          padding: const EdgeInsetsDirectional.all(AppSpacing.s20),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          title,
                          style: context.textTheme.titleMedium,
                        ),
                      ),
                      AppSpacing.s4.vSpace,
                      Text(
                        message,
                        style: context.textTheme.bodyMedium?.copyWith(
                          color: colors.textSecondary,
                        ),
                      ),
                    ],
                  ).expanded(),
                  AppSpacing.s12.hSpace,
                  ExcludeSemantics(
                    child: Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        color: colors.surface,
                        shape: BoxShape.circle,
                      ),
                      child: Icon(
                        Icons.notifications_outlined,
                        color: colors.textAccent,
                      ),
                    ),
                  ),
                ],
              ),
              AppSpacing.s16.vSpace,
              // A Wrap: with a big font the second button drops down.
              Wrap(
                spacing: AppSpacing.s8,
                runSpacing: AppSpacing.s4,
                children: [
                  FilledButton(
                    onPressed: onAction,
                    style: FilledButton.styleFrom(
                      backgroundColor: colors.primaryDark,
                      foregroundColor: colors.onPrimaryDark,
                      minimumSize: const Size(64, 48),
                    ),
                    child: Text(actionLabel),
                  ),
                  if (dismissLabel case final label?)
                    TextButton(
                      onPressed: onDismiss,
                      style: TextButton.styleFrom(
                        foregroundColor: colors.textPrimary,
                        minimumSize: const Size(64, 48),
                      ),
                      child: Text(label),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}

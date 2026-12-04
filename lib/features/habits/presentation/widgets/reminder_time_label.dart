import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:material_ui/material_ui.dart';

/// A small clock and the time a habit reminds at.
class ReminderTimeLabel extends StatelessWidget {
  const new({required this.time, super.key});

  final ReminderTime time;

  @override
  Widget build(BuildContext context) {
    // The date is a placeholder: only the time is shown.
    final text = context.formatters.time(
      DateTime(2000, 1, 1, time.hour, time.minute),
    );

    // A bare "9:00" would not say what it is to a screen reader.
    return Semantics(
      label: context.l10n.habitReminderAt(text),
      excludeSemantics: true,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.schedule, size: 14, color: context.colors.textSecondary),
          AppSpacing.s4.hSpace,
          Flexible(child: Text(text, style: context.textTheme.bodySmall)),
        ],
      ),
    );
  }
}

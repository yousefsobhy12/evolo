import 'dart:async';

import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/di/injection.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/dev/debug_flags.dart';
import 'package:evolo/dev/debug_notifications.dart';
import 'package:evolo/dev/debug_seeder.dart';
import 'package:evolo/features/reminders/data/local_notifications_scheduler.dart';
import 'package:evolo/features/reminders/presentation/utils/reminder_texts_builder.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// TEMPORARY, debug builds only (the caller wraps it in `kDebugMode`).
///
/// It sits on the profile tab: the theme showcase, the sample data and the
/// notification checks. Text is hard-coded English on purpose: it never
/// ships.
class DevMenuButton extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<VoidCallback>(
      tooltip: 'Dev menu',
      icon: const Icon(Icons.more_vert),
      onSelected: (action) => action(),
      itemBuilder: (context) => [
        PopupMenuItem(
          value: () => context.push(AppRoutes.themeShowcase),
          child: const Text('Theme showcase'),
        ),
        const PopupMenuDivider(),
        CheckedPopupMenuItem<VoidCallback>(
          value: () {
            final next = !DebugFlags.simulateSlowLoading;
            DebugFlags.simulateSlowLoading = next;
            // Fire and forget: the checkmark reads the in-memory flag at
            // once, and the row only matters for the next launch.
            unawaited(DebugFlags.persist(getIt<AppDatabase>(), next));
          },
          checked: DebugFlags.simulateSlowLoading,
          child: const Text('Simulate slow loading'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: () => _seed(context),
          child: const Text('Seed sample habits'),
        ),
        PopupMenuItem(
          value: () => _clear(context),
          child: const Text('Clear all habits'),
        ),
        const PopupMenuDivider(),
        PopupMenuItem(
          value: () => _notify(context, (debug) => debug.showNow()),
          child: const Text('Notification now'),
        ),
        PopupMenuItem(
          value: () => _notify(context, (debug) => debug.scheduleSoon()),
          child: const Text('Notification in 2 min'),
        ),
        PopupMenuItem(
          value: () => _notify(context, (debug) => debug.timeFullPlan()),
          child: const Text('Time 200 reminders'),
        ),
        PopupMenuItem(
          value: () => _notify(context, (debug) => debug.pendingCount()),
          child: const Text('Pending count'),
        ),
        PopupMenuItem(
          value: () => _notify(context, (debug) => debug.cancelPending()),
          child: const Text('Cancel pending'),
        ),
      ],
    );
  }

  // These actions start a Future from a plain callback, so they wrap it in
  // `unawaited` and read what they need from `context` before any await.
  static void _seed(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    final arabic =
        context.read<PreferencesCubit>().state.locale.languageCode == 'ar';
    unawaited(
      _report(messenger, () async {
        final count = await DebugSeeder(getIt<AppDatabase>())
            .seed(arabic: arabic);
        return 'Seeded $count sample habits (replaced the old ones)';
      }),
    );
  }

  static void _clear(BuildContext context) {
    final messenger = ScaffoldMessenger.of(context);
    unawaited(
      _report(messenger, () async {
        final count = await DebugSeeder(getIt<AppDatabase>()).clearAll();
        return 'Deleted $count habits';
      }),
    );
  }

  static void _notify(
    BuildContext context,
    Future<String> Function(DebugNotifications debug) action,
  ) {
    final messenger = ScaffoldMessenger.of(context);
    final debug = DebugNotifications(
      getIt<LocalNotificationsScheduler>(),
      reminderTextsFor(getIt<PreferencesCubit>().state.locale.languageCode),
    );
    unawaited(_report(messenger, () => action(debug)));
  }

  static Future<void> _report(
    ScaffoldMessengerState messenger,
    Future<String> Function() task,
  ) async {
    String message;
    try {
      message = await task();
    } on Object catch (error) {
      message = 'Failed: $error';
    }
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }
}

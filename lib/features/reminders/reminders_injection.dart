import 'package:evolo/core/theme/app_colors.dart';
import 'package:evolo/features/reminders/data/local_notifications_scheduler.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';

/// Registers everything the reminders feature needs.
void registerRemindersFeature(GetIt getIt) {
  getIt
    // Registered by its own type too: the dev menu uses its debug tools.
    ..registerLazySingleton<LocalNotificationsScheduler>(
      () => LocalNotificationsScheduler(
        plugin: FlutterLocalNotificationsPlugin(),
        accentColor: AppColors.light.primary,
      ),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => getIt<LocalNotificationsScheduler>(),
    );
}

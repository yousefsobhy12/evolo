import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/theme/app_colors.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/data/local_notifications_scheduler.dart';
import 'package:evolo/features/reminders/data/reminder_prompt_repository_impl.dart';
import 'package:evolo/features/reminders/domain/repositories/reminder_prompt_repository.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_permission_cubit.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_prompt_cubit.dart';
import 'package:evolo/features/reminders/presentation/utils/notification_navigation.dart';
import 'package:evolo/features/reminders/presentation/utils/reminder_texts_builder.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:get_it/get_it.dart';
import 'package:go_router/go_router.dart';

/// Registers everything the reminders feature needs.
void registerRemindersFeature(GetIt getIt) {
  getIt
    // Registered by its own type too: the dev menu uses its debug tools.
    ..registerLazySingleton<LocalNotificationsScheduler>(
      () => LocalNotificationsScheduler(
        plugin: FlutterLocalNotificationsPlugin(),
        accentColor: AppColors.light.primary,
        // The router is looked up at the tap, not now: the scheduler is
        // built before anyone needs the router, and neither should force the
        // other to exist first.
        onNotificationTap: () => openTodayFromNotification(getIt<GoRouter>()),
      ),
    )
    ..registerLazySingleton<ReminderScheduler>(
      () => getIt<LocalNotificationsScheduler>(),
    )
    ..registerLazySingleton<ReminderSync>(
      () => ReminderSync(
        habits: getIt<HabitRepository>(),
        completions: getIt<CompletionRepository>(),
        scheduler: getIt<ReminderScheduler>(),
        textsFor: reminderTextsFor,
        languageCode: getIt<PreferencesCubit>().state.locale.languageCode,
      ),
      dispose: (sync) => sync.dispose(),
    )
    // A screen Cubit: one per habit form.
    ..registerFactory<ReminderPermissionCubit>(
      () => ReminderPermissionCubit(getIt<ReminderScheduler>()),
    )
    ..registerLazySingleton<ReminderPromptRepository>(
      () => ReminderPromptRepositoryImpl(getIt<AppDatabase>()),
    )
    ..registerFactory<ReminderPromptCubit>(
      () => ReminderPromptCubit(
        getIt<HabitRepository>(),
        getIt<ReminderScheduler>(),
        getIt<ReminderPromptRepository>(),
        getIt<ReminderSync>(),
      ),
    );
}

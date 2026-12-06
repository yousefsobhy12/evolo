import 'package:evolo/core/di/injection.dart';
import 'package:evolo/core/l10n/digit_style_scope.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/preferences/presentation/week_start_scope.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:evolo/features/reminders/presentation/widgets/reminder_sync_host.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

class EvoloApp extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return BlocProvider.value(
      value: getIt<PreferencesCubit>(),
      child: ReminderSyncHost(
        sync: getIt<ReminderSync>(),
        child: BlocBuilder<PreferencesCubit, PreferencesState>(
          // A save error must not rebuild the whole app.
          buildWhen: (previous, current) =>
              previous.locale != current.locale ||
              previous.preferences != current.preferences,
          builder: (context, state) {
            return MaterialApp.router(
              debugShowCheckedModeBanner: false,
              onGenerateTitle: (context) => context.l10n.appTitle,
              routerConfig: getIt<GoRouter>(),
              locale: state.locale,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              themeMode: state.themeMode,
              theme: AppTheme.light(state.locale),
              darkTheme: AppTheme.dark(state.locale),
              themeAnimationDuration: reduceMotion
                  ? Duration.zero
                  : AppMotion.themeChange,
              // Above the navigator, so pages and dialogs all see it.
              builder: (context, child) => DigitStyleScope(
                digitStyle: state.preferences.digitStyle,
                child: WeekStartScope(
                  weekStart: state.preferences.weekStart,
                  child: child!,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

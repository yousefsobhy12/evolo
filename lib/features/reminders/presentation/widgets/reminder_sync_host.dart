import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/features/reminders/domain/services/reminder_sync.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

/// Keeps the scheduled reminders matching the habits, for as long as the app
/// is on screen. It shows nothing: it only tells [ReminderSync] about the
/// three moments it cannot see by itself, the app starting, coming back from
/// the background (the day may have changed) and the language changing (the
/// texts of the pending notifications are in the old one).
///
/// Why a widget and not `main()`: the app lifecycle and the language are
/// already here, and it ends with the app, so nothing has to be cleaned up.
class ReminderSyncHost extends StatefulWidget {
  const new({required this.sync, required this.child, super.key});

  final ReminderSync sync;
  final Widget child;

  @override
  State<ReminderSyncHost> createState() => _ReminderSyncHostState();
}

class _ReminderSyncHostState extends State<ReminderSyncHost> {
  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    widget.sync.start();
    _lifecycle = AppLifecycleListener(onResume: widget.sync.onResumed);
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<PreferencesCubit, PreferencesState>(
      listenWhen: (previous, current) => previous.locale != current.locale,
      listener: (context, state) =>
          widget.sync.onLanguageChanged(state.locale.languageCode),
      child: widget.child,
    );
  }
}

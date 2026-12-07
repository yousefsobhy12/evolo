import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/errors/guard.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_sync_status.dart';
import 'package:evolo/features/reminders/domain/entities/reminder_texts.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/domain/usecases/plan_reminders.dart';

/// Keeps the system's scheduled reminders in step with the habits, so no
/// Cubit has to know notifications exist.
///
/// It listens to the habits and the completions, and syncs when either
/// changes, when the app comes back to the foreground (a new day may have
/// started) and when the language changes (the words are fixed when a
/// notification is scheduled).
///
/// Rules:
/// - The first sync waits until both streams have answered, so it never
///   plans from half the data.
/// - Changes that arrive close together become one sync ([_debounce]).
/// - Syncs never overlap. A change that arrives during one makes it run once
///   more afterwards, from the latest data.
/// - While either stream is failing nothing is scheduled, and what is already
///   scheduled stays. The sync resumes by itself when the data comes back.
/// - It never asks for the notification permission: scheduling without it is
///   harmless, and the notifications show once the user allows them.
/// - A failed sync is not retried on its own. The next change, resume or
///   language change tries again.
///
/// Plain Dart: the app's lifecycle and language reach it through
/// [onResumed] and [onLanguageChanged].
final class ReminderSync {
  new({
    required this._habits,
    required this._completions,
    required this._scheduler,
    required this._textsFor,
    required this._languageCode,
    this._planReminders = const PlanReminders(),
    this._now = DateTime.now,
    this._debounce = const Duration(milliseconds: 300),
  });

  final HabitRepository _habits;
  final CompletionRepository _completions;
  final ReminderScheduler _scheduler;

  /// The notification words for a language code (`ar`, `en`).
  final ReminderTexts Function(String languageCode) _textsFor;
  final PlanReminders _planReminders;
  final DateTime Function() _now;
  final Duration _debounce;

  final StreamController<ReminderSyncStatus> _statuses =
      StreamController<ReminderSyncStatus>.broadcast();

  String _languageCode;
  ReminderSyncStatus _status = ReminderSyncStatus.idle;

  List<Habit>? _habitList;
  List<Completion>? _completionList;
  bool _habitsFailing = false;
  bool _completionsFailing = false;

  StreamSubscription<void>? _habitsSubscription;
  StreamSubscription<void>? _completionsSubscription;
  Timer? _timer;
  bool _started = false;
  bool _disposed = false;
  bool _running = false;
  bool _runAgain = false;

  /// The latest outcome, and every later one.
  ReminderSyncStatus get status => _status;
  Stream<ReminderSyncStatus> get statuses => _statuses.stream;

  /// Starts listening. Calling it again does nothing.
  void start() {
    if (_started || _disposed) return;
    _started = true;

    _habitsSubscription = _habits.watchHabits().listen(
      (result) => result.fold(
        (failure) {
          _habitsFailing = true;
          _publish(ReminderSyncStatus(failure: failure));
        },
        (habits) {
          _habitsFailing = false;
          _habitList = habits;
          _requestSync();
        },
      ),
      onError: (Object error) {
        _habitsFailing = true;
        _publish(ReminderSyncStatus(failure: UnexpectedFailure(cause: error)));
      },
    );

    _completionsSubscription = _completions.watchAll().listen(
      (result) => result.fold(
        (failure) {
          _completionsFailing = true;
          _publish(ReminderSyncStatus(failure: failure));
        },
        (completions) {
          _completionsFailing = false;
          _completionList = completions;
          _requestSync();
        },
      ),
      onError: (Object error) {
        _completionsFailing = true;
        _publish(ReminderSyncStatus(failure: UnexpectedFailure(cause: error)));
      },
    );
  }

  /// Runs the sync again from the latest data — what the warning's Retry
  /// button calls. If the data it needs is still failing, the run ends
  /// at once and the failure status stays, so the warning stays too.
  void retry() => _requestSync();

  /// The app is back in the foreground: the day may have changed, and the
  /// user may have changed a permission in the settings.
  void onResumed() => _requestSync();

  /// Notifications already scheduled keep their old words until this runs.
  void onLanguageChanged(String languageCode) {
    if (languageCode == _languageCode) return;
    _languageCode = languageCode;
    _requestSync();
  }

  Future<void> dispose() async {
    if (_disposed) return;
    _disposed = true;
    _timer?.cancel();
    await _habitsSubscription?.cancel();
    await _completionsSubscription?.cancel();
    await _statuses.close();
  }

  bool get _hasData =>
      _habitList != null &&
      _completionList != null &&
      !_habitsFailing &&
      !_completionsFailing;

  void _requestSync() {
    if (_disposed) return;
    _timer?.cancel();
    _timer = Timer(_debounce, () => unawaited(_run()));
  }

  Future<void> _run() async {
    if (_disposed || !_hasData) return;
    if (_running) {
      _runAgain = true;
      return;
    }

    _running = true;
    try {
      do {
        _runAgain = false;
        await _syncOnce();
      } while (_runAgain && !_disposed && _hasData);
    } finally {
      _running = false;
    }
  }

  Future<void> _syncOnce() async {
    // Read now, before the await: whatever arrives while the system works
    // sets `_runAgain`, and the next round reads it.
    final habits = _habitList!;
    final completions = _completionList!;
    final languageCode = _languageCode;

    final result = await guard(() async {
      final plan = _planReminders(
        habits: habits,
        completions: completions,
        now: _now(),
      );
      return await _scheduler.replaceAll(plan, _textsFor(languageCode));
    });

    _publish(
      result.fold(
        (failure) => ReminderSyncStatus(failure: failure),
        (report) => ReminderSyncStatus(report: report),
      ),
    );
  }

  void _publish(ReminderSyncStatus status) {
    if (_disposed || status == _status) return;
    _status = status;
    _statuses.add(status);
  }
}

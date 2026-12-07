import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/domain/repositories/preferences_repository.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/dev/debug_flags.dart';
import 'package:evolo/features/habits/domain/entities/completion.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_history.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/repositories/completion_repository.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/domain/usecases/get_habit_history.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_details_state.dart';
import 'package:evolo/features/habits/presentation/utils/week_start_weekday.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

/// Drives the details screen of one habit.
///
/// It only wires things together: the habits and this habit's completions
/// in, one [HabitDetailsState] out. The rules live in `GetHabitHistory`.
/// Read only: completing belongs to Today.
class HabitDetailsCubit extends Cubit<HabitDetailsState> {
  new(
    this._habitRepository,
    this._completionRepository,
    this._getHabitHistory,
    PreferencesRepository preferences, {
    required this._habitId,
    this._weekStart = Weekday.saturday,
    DateTime Function()? now,
  }) : _now = now ?? DateTime.now,
       _today = CalendarDay.fromDateTime((now ?? DateTime.now)()),
       super(const HabitDetailsState()) {
    _subscribe();
    _watchWeekStart(preferences);
  }

  final HabitRepository _habitRepository;
  final CompletionRepository _completionRepository;
  final GetHabitHistory _getHabitHistory;
  final String _habitId;
  Weekday _weekStart;
  final DateTime Function() _now;

  CalendarDay _today;
  CalendarDay? _pickedDay;

  // Last value of each stream. Null means "not delivered yet".
  List<Habit>? _habits;
  List<Completion>? _completions;
  Failure? _habitsFailure;
  Failure? _completionsFailure;

  bool _isRetrying = false;
  bool _isClosing = false;

  StreamSubscription<Either<Failure, List<Habit>>>? _habitsSubscription;
  StreamSubscription<Either<Failure, WeekStart>>? _weekStartSubscription;
  StreamSubscription<Either<Failure, List<Completion>>>?
  _completionsSubscription;

  /// A press on a cell of the grid. Days that are not judged (before the
  /// habit, the future) and days outside the grid are ignored. Picking today
  /// goes back to following it.
  void selectDay(CalendarDay day) {
    final cell = state.history?.weeks
        .expand((week) => week)
        .where((d) => d.day == day)
        .firstOrNull;
    if (cell == null) return;
    if (cell.status == HabitDayStatus.beforeStart) return;
    if (cell.status == HabitDayStatus.future) return;
    _pickedDay = cell.isToday ? null : day;
    _publish();
  }

  /// Call when the app returns to the foreground: the day may have changed
  /// while it was in the background.
  void refreshToday() {
    final now = CalendarDay.fromDateTime(_now());
    if (now == _today) return;
    _today = now;
    _publish();
  }

  /// Subscribes again after a load failure. Extra calls while one is running
  /// are ignored, so there is never a second pair of subscriptions.
  Future<void> retry() async {
    if (_isRetrying) return;
    _isRetrying = true;
    await _cancelSubscriptions();
    _isRetrying = false;
    if (_isClosing) return;
    _habits = null;
    _completions = null;
    _habitsFailure = null;
    _completionsFailure = null;
    _publish();
    _subscribe();
  }

  @override
  Future<void> close() async {
    _isClosing = true;
    await _weekStartSubscription?.cancel();
    await _cancelSubscriptions();
    return await super.close();
  }

  void _subscribe() {
    // Debug only: with slow loading on, the subscriptions start after a
    // delay, so the loading skeleton stays visible instead of flashing by.
    DebugFlags.delaySubscription(
      isClosed: () => isClosed,
      subscribe: () {
        _habitsSubscription = _habitRepository.watchHabits().listen(_onHabits);
        _completionsSubscription = _completionRepository
            .watchForHabit(_habitId)
            .listen(_onCompletions);
      },
    );
  }

  Future<void> _cancelSubscriptions() async {
    await _habitsSubscription?.cancel();
    await _completionsSubscription?.cancel();
    _habitsSubscription = null;
    _completionsSubscription = null;
  }

  void _watchWeekStart(PreferencesRepository preferences) {
    _weekStartSubscription = preferences.watchWeekStart().listen(
      // A failed read keeps the week as it is: it must not break the screen.
      (result) => result.fold((_) {}, (weekStart) {
        if (weekStart.weekday == _weekStart) return;
        _weekStart = weekStart.weekday;
        _publish();
      }),
    );
  }

  void _onHabits(Either<Failure, List<Habit>> result) {
    result.fold<void>((failure) => _habitsFailure = failure, (habits) {
      _habitsFailure = null;
      _habits = habits;
    });
    _publish();
  }

  void _onCompletions(Either<Failure, List<Completion>> result) {
    result.fold<void>((failure) => _completionsFailure = failure, (
      completions,
    ) {
      _completionsFailure = null;
      _completions = completions;
    });
    _publish();
  }

  /// Builds the whole state from the private fields.
  void _publish() {
    if (isClosed) return;

    final next = _buildState();
    // Bloc skips equal states, except the very first emit, which always goes
    // out. This stops a repeated Loading state while one stream is pending,
    // and a change to another habit never rebuilds this screen.
    if (next == state) return;
    emit(next);
  }

  HabitDetailsState _buildState() {
    final failure = _habitsFailure ?? _completionsFailure;
    if (failure != null) {
      return HabitDetailsState(
        status: HabitDetailsStatus.failure,
        pickedDay: _pickedDay,
        failure: failure,
      );
    }

    final habits = _habits;
    if (habits == null) return HabitDetailsState(pickedDay: _pickedDay);

    final habit = habits.where((h) => h.id == _habitId).firstOrNull;
    // No need to wait for the completions: there is nothing to show.
    if (habit == null) {
      return const HabitDetailsState(status: HabitDetailsStatus.notFound);
    }

    final completions = _completions;
    if (completions == null) return HabitDetailsState(pickedDay: _pickedDay);

    return HabitDetailsState(
      status: HabitDetailsStatus.success,
      habit: habit,
      history: _getHabitHistory(
        habit: habit,
        completions: completions,
        today: _today,
        firstDay: _weekStart,
      ),
      pickedDay: _pickedDay,
    );
  }
}

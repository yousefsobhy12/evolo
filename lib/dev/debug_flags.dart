import 'dart:async';

import 'package:flutter/foundation.dart';

/// Debug-only switches.
///
/// They live in `lib/dev/` and are only reachable from the DevMenu, which
/// itself is only shown in debug builds. The getter also requires
/// [kDebugMode], so in a release build slow loading can never be on — even
/// if the field was somehow set, the value reads as off and nothing is
/// delayed.
abstract final class DebugFlags {
  static bool _simulateSlowLoading = false;

  /// When true, the four skeleton screens (Today, All Habits, Stats, Habit
  /// Details) wait [slowLoadingDelay] before their first load, so the
  /// loading skeleton stays visible long enough to look at it. Local data
  /// loads in milliseconds otherwise, and the skeleton flashes by.
  static bool get simulateSlowLoading => kDebugMode && _simulateSlowLoading;

  static set simulateSlowLoading(bool value) {
    assert(kDebugMode, 'Debug flags are debug-only.');
    _simulateSlowLoading = value;
  }

  /// How long the initial load waits while slow loading is on.
  static const slowLoadingDelay = Duration(seconds: 2);

  /// Runs [subscribe] at once, or after [slowLoadingDelay] when slow
  /// loading is on.
  ///
  /// The wait happens before subscribing, so the cubit stays in its
  /// loading state for the whole delay and the skeleton is on screen. The
  /// delayed run is skipped when [isClosed] reports the cubit closed while
  /// waiting, so closing a screen during the wait leaks no subscription.
  /// Writes, taps and later updates are untouched: only the subscription
  /// start is delayed, and only in debug builds with the flag on.
  static void delaySubscription({
    required bool Function() isClosed,
    required void Function() subscribe,
  }) {
    if (!simulateSlowLoading) {
      subscribe();
      return;
    }
    unawaited(_subscribeLater(isClosed: isClosed, subscribe: subscribe));
  }

  static Future<void> _subscribeLater({
    required bool Function() isClosed,
    required void Function() subscribe,
  }) async {
    await Future<void>.delayed(slowLoadingDelay);
    if (isClosed()) return;
    subscribe();
  }
}

import 'dart:async';

import 'package:evolo/core/database/app_database.dart';
import 'package:flutter/foundation.dart';

/// Debug-only switches.
///
/// They live in `lib/dev/` and are only reachable from the DevMenu, which
/// itself is only shown in debug builds. The getter also requires
/// [kDebugMode], so in a release build slow loading can never be on — even
/// if the field was somehow set, the value reads as off and nothing is
/// delayed.
///
/// The flag is persisted in the app settings table (schema v3, so no
/// migration), read once in `main()` before the first frame. It is stored
/// directly on the table — not through `PreferencesRepository` or
/// `UserPreferences` — so it is never user data: the repository only reads
/// its known keys by name, and the export only writes the named
/// `UserPreferences` fields, so the row can never reach the exported file.
/// The `debug_` prefix marks it as such.
abstract final class DebugFlags {
  static bool _simulateSlowLoading = false;

  /// The key the flag is stored under in the app settings table.
  static const String _storageKey = 'debug_slow_loading';

  /// When true, the four skeleton screens (Today, All Habits, Stats, Habit
  /// Details) wait [slowLoadingDelay] before their first load, so the
  /// loading skeleton stays visible long enough to look at it. Local data
  /// loads in milliseconds otherwise, and the skeleton flashes by.
  static bool get simulateSlowLoading => kDebugMode && _simulateSlowLoading;

  static set simulateSlowLoading(bool value) {
    assert(kDebugMode, 'Debug flags are debug-only.');
    _simulateSlowLoading = value;
  }

  /// Reads the persisted flag (debug builds only). Called once in `main()`
  /// before the first frame, so the very first screen (Today) already
  /// waits when the toggle was left on. Absent, or anything but 'true',
  /// means off.
  static Future<void> restore(AppDatabase database) async {
    if (!kDebugMode) return;
    final row = await (database.select(
      database.appSettings,
    )..where((row) => row.settingKey.equals(_storageKey))).getSingleOrNull();
    _simulateSlowLoading = row?.settingValue == 'true';
  }

  /// Writes the flag (debug builds only). On writes the row, off deletes
  /// it, so an absent row always means off. Called from the DevMenu toggle.
  static Future<void> persist(AppDatabase database, bool value) async {
    if (!kDebugMode) return;
    if (value) {
      await database
          .into(database.appSettings)
          .insertOnConflictUpdate(
            AppSettingsCompanion.insert(
              settingKey: _storageKey,
              settingValue: 'true',
            ),
          );
    } else {
      await (database.delete(
        database.appSettings,
      )..where((row) => row.settingKey.equals(_storageKey))).go();
    }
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

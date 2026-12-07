/// What the user's plan lets them do: the one place a paid plan would change
/// the app. Dart only, so the domain can ask it too.
///
/// Today every user gets everything ([AllUnlocked]), so the app can be shown
/// in full. A paid plan later is one more implementation, registered instead.
/// There is no paywall and no payment code here: this is only the seam.
///
/// A limit is `null` when there is none. This is a UX gate on the screens,
/// not a security feature: an app that works offline cannot hide a feature
/// from its own user, and does not try to.
abstract interface class Entitlements {
  /// The most habits the user can have, or null for no limit.
  int? get maxHabits;
}

extension EntitlementsRules on Entitlements {
  /// Whether one more habit fits when the user already has [existing].
  bool canAddHabit(int existing) {
    final max = maxHabits;
    return max == null || existing < max;
  }
}

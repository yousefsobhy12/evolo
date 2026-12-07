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

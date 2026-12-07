import 'package:evolo/core/entitlements/entitlements.dart';

/// Everything on, no limits: what every user has in this version.
final class AllUnlocked implements Entitlements {
  const new();

  @override
  int? get maxHabits => null;
}

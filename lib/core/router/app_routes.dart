abstract final class AppRoutes {
  static const today = '/';
  static const onboarding = '/onboarding';
  static const allHabits = '/habits';
  static const stats = '/stats';
  static const profile = '/profile';
  static const newHabit = '/habits/new';

  /// The route definition of the details screen. Declare it after
  /// [newHabit], or "new" would be read as an id.
  static const habitDetailsPattern = '/habits/:id';

  /// The address of the details screen of one habit.
  static String habitDetails(String id) => '/habits/${Uri.encodeComponent(id)}';

  /// The route definition (with the `:id` parameter).
  static const editHabitPattern = '/habits/:id/edit';

  /// The address of the edit screen of one habit.
  static String editHabit(String id) =>
      '/habits/${Uri.encodeComponent(id)}/edit';

  static const themeShowcase = '/dev/theme-showcase';
}

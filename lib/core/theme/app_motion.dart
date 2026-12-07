abstract final class AppMotion {
  static const Duration themeChange = Duration(milliseconds: 200);

  /// A setting appearing or going away.
  static const Duration reveal = Duration(milliseconds: 300);

  /// A choice changing its look: a ring appearing, a picture swapping.
  static const Duration select = Duration(milliseconds: 200);

  /// The check circle popping when a habit is completed: out and back.
  static const Duration pop = Duration(milliseconds: 200);

  /// The highlight sweeping across a loading skeleton. One slow sweep, so
  /// the shimmer reads as "working", not as flashing.
  static const Duration shimmer = Duration(milliseconds: 1200);
}

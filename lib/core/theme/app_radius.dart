/// Corner radii from design section 3.4.
/// Uniform radii are RTL-safe; asymmetric ones must use BorderRadiusDirectional.
abstract final class AppRadius {
  static const double tile = 14;
  static const double card = 20;
  static const double reminder = 24;
  static const double navBar = 28;

  /// PROVISIONAL: not specified in the design, verify against the shot.
  static const double input = 20;

  /// Full pill (buttons, bars). Use with a large value or StadiumBorder.
  static const double pill = 999;

  /// iOS 17-style glass surfaces (menus, floating panels): very round,
  /// so the frost reads as a floating sheet rather than a card.
  static const double glass = 24;
}

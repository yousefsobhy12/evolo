import 'package:material_ui/material_ui.dart';

// Raw tile bases (Light values). Dark tiles blend these over the surface.
// S6: opacity is one constant so it can be tuned by eye on a real device
// (20% looked pale in the Dark Showcase; raise to ~0.28 if it still does).
const _darkTileAlpha = 0.2;
const _orangeTile = Color(0xFFFED6B9);
const _greenTile = Color(0xFFDFE9B4);
const _pinkTile = Color(0xFFFFDDF6);
const _darkSurface = Color(0xFF2A1E19);

@immutable
class AppColors extends ThemeExtension<AppColors> {
  const new({
    required this.background,
    required this.surface,
    required this.surfaceMuted,
    required this.dayPill,
    required this.primary,
    required this.onPrimary,
    required this.primaryDark,
    required this.onPrimaryDark,
    required this.ink,
    required this.onInk,
    required this.reminderCard,
    required this.textPrimary,
    required this.textSecondary,
    required this.textAccent,
    required this.tileOrange,
    required this.tileGreen,
    required this.tilePink,
    required this.onTileOrange,
    required this.onTileGreen,
    required this.onTilePink,
    required this.barBrown,
    required this.barRust,
    required this.barOlive,
    required this.barPink,
    required this.onBarBrown,
    required this.onBarRust,
    required this.onBarOlive,
    required this.onBarPink,
    required this.barTrack,
    required this.checkRing,
    required this.error,
    required this.onError,
    required this.outline,
    required this.navBar,
    required this.onNavBar,
    required this.navHighlight,
    required this.onNavHighlight,
    required this.heatEmpty,
    required this.heatLow,
    required this.heatMid,
    required this.heatFull,
  });

  final Color background;
  final Color surface;
  final Color surfaceMuted;
  final Color dayPill;
  final Color primary;
  final Color onPrimary;
  final Color primaryDark;
  final Color onPrimaryDark;
  final Color ink;
  final Color onInk;
  final Color reminderCard;
  final Color textPrimary;
  final Color textSecondary;
  final Color textAccent;
  final Color tileOrange;
  final Color tileGreen;
  final Color tilePink;
  final Color outline;

  /// The fill of the floating bottom bar, dark in both themes.
  final Color navBar;

  /// The icons of the closed tabs on [navBar].
  final Color onNavBar;

  /// The circle behind the open tab. Softer than [primary] on purpose: solid
  /// orange on the bar is left to the add button, the action.
  final Color navHighlight;

  /// The open tab's icon on [navHighlight].
  final Color onNavHighlight;

  /// The heatmap ramp of the habit details screen (S9): nothing done, under
  /// half of the goal, at least half, and the goal reached. The empty step
  /// is a white square in Light and an elevated tone in Dark; its outline
  /// and shadow, not fill contrast, separate it from the card.
  final Color heatEmpty;
  final Color heatLow;
  final Color heatMid;
  final Color heatFull;

  /// Habit icon color on each tile. Light: a darker shade of the tile's own
  /// hue, as in the design. Dark: the pastel itself on the darkened tile.
  final Color onTileOrange;
  final Color onTileGreen;
  final Color onTilePink;
  final Color barBrown;
  final Color barRust;
  final Color barOlive;
  final Color barPink;

  /// Number color on each Pill bar (S8). Chosen per bar, per theme, so the
  /// number reaches 4.5:1 on its own fill (white fails on olive and pink).
  final Color onBarBrown;
  final Color onBarRust;
  final Color onBarOlive;
  final Color onBarPink;
  final Color barTrack;
  final Color checkRing;
  final Color error;
  final Color onError;

  static const light = AppColors(
    background: Color(0xFFF8F2EF),
    surface: Color(0xFFFFFFFF),
    surfaceMuted: Color(0xFFEFE6E1), // provisional
    dayPill: Color(0xFFFAFAFA),
    primary: Color(0xFFFF7617),
    onPrimary: Color(0xFF3B1F14), // accessible: 5.64:1 on primary
    primaryDark: Color(0xFF652E06),
    onPrimaryDark: Color(0xFFFFFFFF),
    ink: Color(0xFF292D32),
    onInk: Color(0xFFFFFFFF),
    reminderCard: Color(0xFFFFD7B9),
    textPrimary: Color(0xFF1A1A1A),
    textSecondary: Color(0xFF545454),
    textAccent: Color(0xFFB8500F), // accessible orange text: 4.52:1
    tileOrange: _orangeTile,
    tileGreen: _greenTile,
    tilePink: _pinkTile,
    onTileOrange: Color(0xFFB8500F),
    onTileGreen: Color(0xFF5C6E14),
    onTilePink: Color(0xFFA8327F),
    barBrown: Color(0xFF513632),
    barRust: Color(0xFF98460E),
    // Darkened in S13 to reach 3:1 on the surface (were 2.87 and 2.44).
    // The dark number on them stays readable: 4.66 and 4.98.
    barOlive: Color(0xFF7A8F27),
    barPink: Color(0xFFD166A8),
    onBarBrown: Color(0xFFFFFFFF), // 10.92:1
    onBarRust: Color(0xFFFFFFFF), // 6.53:1
    onBarOlive: Color(0xFF2B1810), // 5.89:1
    onBarPink: Color(0xFF2B1810), // 6.93:1
    barTrack: Color(0xFFEFE6E1),
    // Design value was 0xFFC9C4C0 (~1.8:1, fails 3:1 for UI components).
    checkRing: Color(0xFF8C8580),
    error: Color(0xFFB3261E),
    onError: Color(0xFFFFFFFF),
    outline: Color(0xFF8C8580),
    // A warm brown, like the rest of the palette. `ink` is a cool grey that
    // looked foreign on a surface this large.
    navBar: Color(0xFF3B241B),
    onNavBar: Color(0xFFDDCFC7), // 9.5:1
    navHighlight: Color(0xFFFFD7B9), // 10.8:1 on navBar
    onNavHighlight: Color(0xFF3B1F14), // 11.3:1 on navHighlight
    // The empty square is white like the card (visual-test feedback): the
    // 1px outline and shadow around it (see HabitHeatmapCell) are what
    // separate one untouched day from the next.
    heatEmpty: Color(0xFFFFFFFF), // = surface, separated by outline+shadow
    heatLow: Color(0xFFD8A789), // 2.14:1
    heatMid: Color(0xFFC87B4C), // 3.28:1
    // `textAccent`, not `primary`: it keeps the steps further apart.
    heatFull: Color(0xFFB8500F), // 5.01:1 on surface
  );

  // Not const: tile colors are computed with Color.alphaBlend.
  static final dark = AppColors(
    background: const Color(0xFF1C1411),
    surface: _darkSurface,
    surfaceMuted: const Color(0xFF36271F),
    dayPill: const Color(0xFF36271F), // provisional
    primary: const Color(0xFFFF7617),
    onPrimary: const Color(0xFF1C1411),
    // Decided in S6: the Light brown disappears on the dark background, so
    // the FAB and "Set Now" use the same orange as `primary` here.
    primaryDark: const Color(0xFFFF7617),
    onPrimaryDark: const Color(0xFF1C1411),
    ink: const Color(0xFFF8F2EF), // inverted: dark ink is invisible on dark bg
    onInk: const Color(0xFF1C1411),
    reminderCard: const Color(0xFF3D2418),
    textPrimary: const Color(0xFFF8F2EF),
    textSecondary: const Color(0xFFA89A92),
    textAccent: const Color(0xFFFF7617),
    tileOrange: Color.alphaBlend(
      _orangeTile.withValues(alpha: _darkTileAlpha),
      _darkSurface,
    ),
    tileGreen: Color.alphaBlend(
      _greenTile.withValues(alpha: _darkTileAlpha),
      _darkSurface,
    ),
    tilePink: Color.alphaBlend(
      _pinkTile.withValues(alpha: _darkTileAlpha),
      _darkSurface,
    ),
    onTileOrange: _orangeTile,
    onTileGreen: _greenTile,
    onTilePink: _pinkTile,
    barBrown: const Color(0xFF8C6A5F), // lightened to reach 3:1 on surface
    barRust: const Color(0xFFC2631F), // lightened to reach 3:1 on surface
    // Darkened in S13 with Light (shared token): 3.63 / 3.40 here too.
    barOlive: const Color(0xFF7A8F27),
    barPink: const Color(0xFFD166A8),
    onBarBrown: const Color(0xFFFFFFFF), // 4.84:1
    // White on the lightened rust is 4.12:1 and #2B1810 is 4.11:1: both fail.
    onBarRust: const Color(0xFF140C09), // 4.69:1
    onBarOlive: const Color(0xFF2B1810), // 5.89:1
    onBarPink: const Color(0xFF2B1810), // 6.93:1
    barTrack: const Color(0xFF36271F),
    checkRing: const Color(0xFF7A6B63),
    error: const Color(0xFFFF8A80),
    onError: const Color(0xFF1C1411),
    outline: const Color(0xFF7A6B63),
    // Not `surface`: the cards that scroll behind the bar use it. And not
    // `ink`, which is almost white here.
    navBar: const Color(0xFF36271F),
    onNavBar: const Color(0xFFCDBFB7), // 8.0:1
    navHighlight: const Color(0xFFFFD7B9), // 10.7:1 on navBar
    onNavHighlight: const Color(0xFF3B1F14), // 11.3:1 on navHighlight
    // An elevated warm tone above the dark surface (1.33:1), with the same
    // outline and shadow as Light separating each empty square.
    heatEmpty: const Color(0xFF453126), // 1.33:1 on surface
    heatLow: const Color(0xFF984E1B), // 2.65:1
    heatMid: const Color(0xFFC96119), // 4.01:1
    heatFull: const Color(0xFFFF7617), // 6.05:1 on surface
  );

  /// The thin edge of the bottom bar. It keeps the dark bar apart from the
  /// dark background. Derived from [onNavBar], so it always follows it.
  Color get navBarBorder => onNavBar.withValues(alpha: 0.12);

  /// The hatch lines on [barTrack]. Derived (not a token) so it always
  /// follows the track, and tested so a number on it stays readable.
  Color get barTrackStripe =>
      Color.alphaBlend(textPrimary.withValues(alpha: 0.08), barTrack);

  @override
  AppColors copyWith({
    Color? background,
    Color? surface,
    Color? surfaceMuted,
    Color? dayPill,
    Color? primary,
    Color? onPrimary,
    Color? primaryDark,
    Color? onPrimaryDark,
    Color? ink,
    Color? onInk,
    Color? reminderCard,
    Color? textPrimary,
    Color? textSecondary,
    Color? textAccent,
    Color? tileOrange,
    Color? tileGreen,
    Color? tilePink,
    Color? onTileOrange,
    Color? onTileGreen,
    Color? onTilePink,
    Color? barBrown,
    Color? barRust,
    Color? barOlive,
    Color? barPink,
    Color? onBarBrown,
    Color? onBarRust,
    Color? onBarOlive,
    Color? onBarPink,
    Color? barTrack,
    Color? checkRing,
    Color? error,
    Color? onError,
    Color? outline,
    Color? navBar,
    Color? onNavBar,
    Color? navHighlight,
    Color? onNavHighlight,
    Color? heatEmpty,
    Color? heatLow,
    Color? heatMid,
    Color? heatFull,
  }) {
    return AppColors(
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceMuted: surfaceMuted ?? this.surfaceMuted,
      dayPill: dayPill ?? this.dayPill,
      primary: primary ?? this.primary,
      onPrimary: onPrimary ?? this.onPrimary,
      primaryDark: primaryDark ?? this.primaryDark,
      onPrimaryDark: onPrimaryDark ?? this.onPrimaryDark,
      ink: ink ?? this.ink,
      onInk: onInk ?? this.onInk,
      reminderCard: reminderCard ?? this.reminderCard,
      textPrimary: textPrimary ?? this.textPrimary,
      textSecondary: textSecondary ?? this.textSecondary,
      textAccent: textAccent ?? this.textAccent,
      tileOrange: tileOrange ?? this.tileOrange,
      tileGreen: tileGreen ?? this.tileGreen,
      tilePink: tilePink ?? this.tilePink,
      onTileOrange: onTileOrange ?? this.onTileOrange,
      onTileGreen: onTileGreen ?? this.onTileGreen,
      onTilePink: onTilePink ?? this.onTilePink,
      barBrown: barBrown ?? this.barBrown,
      barRust: barRust ?? this.barRust,
      barOlive: barOlive ?? this.barOlive,
      barPink: barPink ?? this.barPink,
      onBarBrown: onBarBrown ?? this.onBarBrown,
      onBarRust: onBarRust ?? this.onBarRust,
      onBarOlive: onBarOlive ?? this.onBarOlive,
      onBarPink: onBarPink ?? this.onBarPink,
      barTrack: barTrack ?? this.barTrack,
      checkRing: checkRing ?? this.checkRing,
      error: error ?? this.error,
      onError: onError ?? this.onError,
      outline: outline ?? this.outline,
      navBar: navBar ?? this.navBar,
      onNavBar: onNavBar ?? this.onNavBar,
      navHighlight: navHighlight ?? this.navHighlight,
      onNavHighlight: onNavHighlight ?? this.onNavHighlight,
      heatEmpty: heatEmpty ?? this.heatEmpty,
      heatLow: heatLow ?? this.heatLow,
      heatMid: heatMid ?? this.heatMid,
      heatFull: heatFull ?? this.heatFull,
    );
  }

  @override
  AppColors lerp(ThemeExtension<AppColors>? other, double t) {
    if (other is! AppColors) return this;
    return AppColors(
      background: Color.lerp(background, other.background, t)!,
      surface: Color.lerp(surface, other.surface, t)!,
      surfaceMuted: Color.lerp(surfaceMuted, other.surfaceMuted, t)!,
      dayPill: Color.lerp(dayPill, other.dayPill, t)!,
      primary: Color.lerp(primary, other.primary, t)!,
      onPrimary: Color.lerp(onPrimary, other.onPrimary, t)!,
      primaryDark: Color.lerp(primaryDark, other.primaryDark, t)!,
      onPrimaryDark: Color.lerp(onPrimaryDark, other.onPrimaryDark, t)!,
      ink: Color.lerp(ink, other.ink, t)!,
      onInk: Color.lerp(onInk, other.onInk, t)!,
      reminderCard: Color.lerp(reminderCard, other.reminderCard, t)!,
      textPrimary: Color.lerp(textPrimary, other.textPrimary, t)!,
      textSecondary: Color.lerp(textSecondary, other.textSecondary, t)!,
      textAccent: Color.lerp(textAccent, other.textAccent, t)!,
      tileOrange: Color.lerp(tileOrange, other.tileOrange, t)!,
      tileGreen: Color.lerp(tileGreen, other.tileGreen, t)!,
      tilePink: Color.lerp(tilePink, other.tilePink, t)!,
      onTileOrange: Color.lerp(onTileOrange, other.onTileOrange, t)!,
      onTileGreen: Color.lerp(onTileGreen, other.onTileGreen, t)!,
      onTilePink: Color.lerp(onTilePink, other.onTilePink, t)!,
      barBrown: Color.lerp(barBrown, other.barBrown, t)!,
      barRust: Color.lerp(barRust, other.barRust, t)!,
      barOlive: Color.lerp(barOlive, other.barOlive, t)!,
      barPink: Color.lerp(barPink, other.barPink, t)!,
      onBarBrown: Color.lerp(onBarBrown, other.onBarBrown, t)!,
      onBarRust: Color.lerp(onBarRust, other.onBarRust, t)!,
      onBarOlive: Color.lerp(onBarOlive, other.onBarOlive, t)!,
      onBarPink: Color.lerp(onBarPink, other.onBarPink, t)!,
      barTrack: Color.lerp(barTrack, other.barTrack, t)!,
      checkRing: Color.lerp(checkRing, other.checkRing, t)!,
      error: Color.lerp(error, other.error, t)!,
      onError: Color.lerp(onError, other.onError, t)!,
      outline: Color.lerp(outline, other.outline, t)!,
      navBar: Color.lerp(navBar, other.navBar, t)!,
      onNavBar: Color.lerp(onNavBar, other.onNavBar, t)!,
      navHighlight: Color.lerp(navHighlight, other.navHighlight, t)!,
      onNavHighlight: Color.lerp(onNavHighlight, other.onNavHighlight, t)!,
      heatEmpty: Color.lerp(heatEmpty, other.heatEmpty, t)!,
      heatLow: Color.lerp(heatLow, other.heatLow, t)!,
      heatMid: Color.lerp(heatMid, other.heatMid, t)!,
      heatFull: Color.lerp(heatFull, other.heatFull, t)!,
    );
  }
}

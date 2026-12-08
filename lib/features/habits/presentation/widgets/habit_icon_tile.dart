import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/presentation/utils/habit_color_style.dart';
import 'package:evolo/features/habits/presentation/utils/habit_icons.dart';
import 'package:material_ui/material_ui.dart';

/// A habit's icon on its colored 48x48 tile. Decoration: the habit's name is
/// always next to it, so screen readers skip it.
///
/// With a [heroTag] the tile flies to the habit details on the same tag.
/// The tag must be unique per habit ([heroTagFor]). The same habit is shown
/// in two tabs at once, so the hero only offers itself when its branch is
/// the one on screen: the shell wraps a hidden branch in
/// `TickerMode(enabled: false)`, and [HeroMode] follows it, so the hero
/// visitor never sees the hidden copy (it would throw for a duplicate tag,
/// or fly the icon in from behind the open page). With Reduce Motion on,
/// the icon jumps instead of flying.
class HabitIconTile extends StatelessWidget {
  const new({
    required this.iconKey,
    required this.color,
    this.heroTag,
    super.key,
  });

  final String iconKey;
  final HabitColor color;

  /// Flies to the details page on this tag, or null for no flight.
  final String? heroTag;

  static String heroTagFor(String habitId) => 'habit-icon-$habitId';

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    final tile = ExcludeSemantics(
      child: Container(
        width: 48,
        height: 48,
        decoration: BoxDecoration(
          color: color.tileBackground(colors),
          borderRadius: BorderRadius.circular(AppRadius.tile),
        ),
        child: Icon(
          HabitIcons.resolve(iconKey),
          size: 24,
          color: color.tileForeground(colors),
        ),
      ),
    );

    final tag = heroTag;
    if (tag == null) return tile;
    return HeroMode(
      enabled:
          TickerMode.valuesOf(context).enabled &&
          !MediaQuery.disableAnimationsOf(context),
      child: Hero(tag: tag, child: tile),
    );
  }
}

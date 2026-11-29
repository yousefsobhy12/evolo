import 'package:evolo/core/extensions/extensions.dart';
import 'package:material_ui/material_ui.dart';

/// TEMPORARY: stands where the user's avatar will be once the local profile
/// exists (S11).
///
/// It is decoration only: not a button, and hidden from screen readers.
/// Whatever wraps it gives it a name when it can be tapped.
class ProfileAvatarPlaceholder extends StatelessWidget {
  const new({this.size = defaultSize, super.key});

  static const double defaultSize = 60;

  /// The icon keeps this share of the circle at every [size].
  static const double _iconRatio = 32 / defaultSize;

  final double size;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        decoration: BoxDecoration(
          color: colors.tileOrange,
          shape: BoxShape.circle,
        ),
        child: Icon(
          Icons.person_outline,
          size: size * _iconRatio,
          color: colors.onTileOrange,
        ),
      ),
    );
  }
}

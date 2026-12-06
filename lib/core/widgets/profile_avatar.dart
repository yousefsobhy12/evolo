import 'package:evolo/core/widgets/avatar_presets.dart';
import 'package:evolo/core/widgets/profile_avatar_placeholder.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_svg/flutter_svg.dart';

/// The picture of the user: the chosen avatar in a circle, or the person icon
/// when there is none (or the key is not known).
///
/// Decoration only, hidden from screen readers, like the placeholder. Whatever
/// wraps it gives it a name when it can be tapped.
class ProfileAvatar extends StatelessWidget {
  const new({
    this.avatarKey,
    this.size = ProfileAvatarPlaceholder.defaultSize,
    super.key,
  });

  /// A key of [AvatarPresets], or null for none.
  final String? avatarKey;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = AvatarPresets.assetOf(avatarKey);
    if (asset == null) return ProfileAvatarPlaceholder(size: size);

    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: ClipOval(
          child: SvgPicture.asset(
            asset,
            width: size,
            height: size,
            fit: BoxFit.cover,
          ),
        ),
      ),
    );
  }
}

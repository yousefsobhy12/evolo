import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// The large avatar at the top of the profile, with a small edit button on its
/// rim. Both open the avatar choices ([onEdit]): the choices themselves are not
/// on the page.
///
/// The button is a 32 circle inside a 48 touch area. The area has to sit inside
/// this widget, because Flutter delivers no touch outside the bounds of its
/// parent, so the widget is larger than the avatar by the part of the area that
/// sticks out. The button is placed at the end side, which Arabic mirrors.
class ProfileAvatarHeader extends StatelessWidget {
  const new({required this.avatarKey, required this.onEdit, super.key});

  /// The avatar to draw. Null, or a key that is not a preset, is the person
  /// icon.
  final String? avatarKey;

  final VoidCallback onEdit;

  /// The avatar itself (96 by 96), for tests.
  static const ValueKey<String> avatarWidgetKey = ValueKey('profile-avatar');

  /// The edit button's touch area, for tests.
  static const ValueKey<String> editButtonKey = ValueKey('profile-avatar-edit');

  static const double avatarSize = 96;
  static const double _touchSize = 48;
  static const double _buttonSize = 32;

  /// The room around the avatar that the touch area needs.
  static const double _room = 12;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.select;

    return SizedBox.square(
      dimension: avatarSize + 2 * _room,
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Tapping the picture works too. It adds no screen-reader node: the
          // button next to it is the one that is announced.
          GestureDetector(
            onTap: onEdit,
            excludeFromSemantics: true,
            child: SizedBox.square(
              key: avatarWidgetKey,
              dimension: avatarSize,
              // A new avatar fades in over the old one.
              child: AnimatedSwitcher(
                duration: duration,
                child: ProfileAvatar(
                  key: ValueKey(avatarKey),
                  avatarKey: avatarKey,
                  size: avatarSize,
                ),
              ),
            ),
          ),
          PositionedDirectional(
            end: 0,
            bottom: 0,
            width: _touchSize,
            height: _touchSize,
            child: Semantics(
              container: true,
              button: true,
              label: l10n.profileAvatarEdit,
              excludeSemantics: true,
              onTap: onEdit,
              child: Tooltip(
                message: l10n.profileAvatarEdit,
                child: InkResponse(
                  key: editButtonKey,
                  onTap: onEdit,
                  customBorder: const CircleBorder(),
                  child: Center(
                    child: Container(
                      width: _buttonSize,
                      height: _buttonSize,
                      decoration: BoxDecoration(
                        color: colors.primary,
                        shape: BoxShape.circle,
                        // Separates it from the picture under it.
                        border: Border.all(color: colors.background, width: 2),
                      ),
                      child: Icon(
                        Icons.edit,
                        size: 16,
                        color: colors.onPrimary,
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

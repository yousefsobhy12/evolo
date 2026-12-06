import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/avatar_presets.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// The avatars to pick from: "no avatar" first, then every preset.
///
/// The picked one has a ring and a check mark, so it is not told by color
/// alone. Each option is 48 wide, the least a finger needs.
class ProfileAvatarPicker extends StatelessWidget {
  const new({required this.selectedKey, required this.onSelected, super.key});

  /// The picked key. Null, or a key that is not a preset, selects "none".
  final String? selectedKey;

  /// Called with a preset key, or null for "no avatar".
  final ValueChanged<String?> onSelected;

  static const double optionSize = 48;

  /// The key of the option for [avatarKey] (null is "none"), for tests.
  static ValueKey<String> optionKey(String? avatarKey) =>
      ValueKey('avatar-option-${avatarKey ?? 'none'}');

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final picked = AvatarPresets.assetOf(selectedKey) == null
        ? null
        : selectedKey;

    return Wrap(
      spacing: AppSpacing.s12,
      runSpacing: AppSpacing.s12,
      children: [
        _Option(
          key: optionKey(null),
          label: l10n.profileAvatarNone,
          isSelected: picked == null,
          onTap: () => onSelected(null),
          avatarKey: null,
        ),
        for (final (index, key) in AvatarPresets.keys.indexed)
          _Option(
            key: optionKey(key),
            label: context.formatters.digits(
              l10n.profileAvatarOption(index + 1),
            ),
            isSelected: key == picked,
            onTap: () => onSelected(key),
            avatarKey: key,
          ),
      ],
    );
  }
}

class _Option extends StatelessWidget {
  const new({
    required this.label,
    required this.isSelected,
    required this.onTap,
    required this.avatarKey,
    super.key,
  });

  final String label;
  final bool isSelected;
  final VoidCallback onTap;
  final String? avatarKey;

  static const double _ring = 2;
  static const double _gap = 3;
  static const double _badge = 18;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : AppMotion.select;
    const size = ProfileAvatarPicker.optionSize;

    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: label,
      excludeSemantics: true,
      onTap: onTap,
      child: SizedBox.square(
        dimension: size,
        child: Stack(
          clipBehavior: Clip.none,
          children: [
            InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: AnimatedContainer(
                duration: duration,
                width: size,
                height: size,
                padding: const EdgeInsets.all(_gap),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  border: Border.all(
                    color: isSelected ? colors.textAccent : colors.surface,
                    width: _ring,
                  ),
                ),
                child: ProfileAvatar(
                  avatarKey: avatarKey,
                  size: size - 2 * (_gap + _ring),
                ),
              ),
            ),
            PositionedDirectional(
              end: -2,
              bottom: -2,
              child: IgnorePointer(
                child: AnimatedOpacity(
                  duration: duration,
                  opacity: isSelected ? 1 : 0,
                  child: Container(
                    width: _badge,
                    height: _badge,
                    decoration: BoxDecoration(
                      color: colors.textAccent,
                      shape: BoxShape.circle,
                      border: Border.all(color: colors.background, width: 2),
                    ),
                    child: Icon(Icons.check, size: 12, color: colors.surface),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/utils/breakpoints.dart';
import 'package:evolo/core/widgets/avatar_presets.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:material_ui/material_ui.dart';

/// The tabs of the bottom bar, in the order they are drawn from the start
/// side. The router must declare its branches in this same order.
enum AppNavTab { home, habits, stats, profile }

/// The floating bottom bar of the app: a dark capsule with two tabs on each
/// side, a circle that slides to the open tab, and the button that adds a
/// habit raised in the middle.
///
/// It only draws and reports taps. It knows nothing about routes or cubits,
/// so the shell decides what a tap does. It goes in
/// `Scaffold.bottomNavigationBar` with `extendBody: true`, so the page
/// scrolls behind it.
class AppNavBar extends StatelessWidget {
  const new({
    required this.currentTab,
    required this.onTabSelected,
    required this.onAddPressed,
    this.avatarKey,
    super.key,
  });

  final AppNavTab currentTab;

  /// The avatar the profile tab shows, or null for the person icon.
  final String? avatarKey;

  /// Also called for the tab that is already open.
  final ValueChanged<AppNavTab> onTabSelected;

  final VoidCallback onAddPressed;

  static const double capsuleHeight = 68;

  /// How far the add button rises above the capsule.
  static const double addButtonRise = 22;

  /// The ring around the add button, in the color of the capsule.
  static const double _addButtonRing = 4;

  static const double highlightSize = 48;

  static const ValueKey<String> highlightKey = ValueKey('nav-highlight');

  static const slideDuration = Duration(milliseconds: 320);

  /// The tabs, plus the empty place under the add button.
  static final int _slotCount = AppNavTab.values.length + 1;

  /// The empty place in the middle.
  static final int _addSlot = AppNavTab.values.length ~/ 2;

  static int _slotOf(AppNavTab tab) =>
      tab.index < _addSlot ? tab.index : tab.index + 1;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      // The gap under the bar on a phone with no system navigation area. When
      // there is one, the larger of the two is used.
      minimum: const EdgeInsets.only(bottom: AppSpacing.s12),
      child: Center(
        // The bottomNavigationBar slot may be as tall as the screen. Without
        // this, Center would take all of it and leave no room for the page.
        heightFactor: 1,
        child: ConstrainedBox(
          // As wide as the page content, so they line up on a tablet.
          constraints: const BoxConstraints(
            maxWidth: Breakpoints.maxContentWidth,
          ),
          child: Padding(
            padding: const EdgeInsetsDirectional.symmetric(
              horizontal: AppSpacing.screen,
            ),
            // The height includes the raised part of the add button. A child
            // drawn outside its parent's bounds would not receive taps there.
            child: SizedBox(
              height: capsuleHeight + addButtonRise,
              child: Stack(
                children: [
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    bottom: 0,
                    height: capsuleHeight,
                    child: _capsule(context),
                  ),
                  PositionedDirectional(
                    start: 0,
                    end: 0,
                    top: 0,
                    child: _AddButton(
                      ring: _addButtonRing,
                      onPressed: onAddPressed,
                    ).centered(),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _capsule(BuildContext context) {
    final colors = context.colors;
    // "Remove animations" in the system settings: the circle jumps.
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    // The capsule is glass tinted with the bar color, so the page shows
    // blurred through it while it stays dark brown. The transparent
    // Material inside is what the tab ripples paint on.
    return GlassSurface(
      tint: colors.navBar,
      borderRadius: const BorderRadius.all(Radius.circular(AppRadius.navBar)),
      child: Material(
        type: MaterialType.transparency,
        clipBehavior: Clip.antiAlias,
        shape: const RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(AppRadius.navBar)),
        ),
        child: Stack(
          fit: StackFit.expand,
          children: [
            AnimatedAlign(
              duration: reduceMotion ? Duration.zero : slideDuration,
              curve: Curves.easeOutCubic,
              // The highlight is one slot wide. -1 puts it on the first slot
              // from the start side and 1 on the last one, so it mirrors itself
              // in Arabic.
              alignment: AlignmentDirectional(
                _slotOf(currentTab) / (_slotCount - 1) * 2 - 1,
                0,
              ),
              child: FractionallySizedBox(
                widthFactor: 1 / _slotCount,
                child: Container(
                  key: highlightKey,
                  width: highlightSize,
                  height: highlightSize,
                  decoration: BoxDecoration(
                    color: colors.navHighlight,
                    shape: BoxShape.circle,
                  ),
                ).centered(),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var slot = 0; slot < _slotCount; slot++)
                  if (slot == _addSlot)
                    const Spacer()
                  else
                    _item(AppNavTab.values[slot < _addSlot ? slot : slot - 1])
                        .expanded(),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _item(AppNavTab tab) {
    return _NavItem(
      key: ValueKey(tab),
      tab: tab,
      isSelected: tab == currentTab,
      avatarKey: avatarKey,
      onTap: () => onTabSelected(tab),
    );
  }
}

/// The action of the app, raised out of the capsule.
class _AddButton extends StatelessWidget {
  const new({required this.ring, required this.onPressed});

  final double ring;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    // The same glass as the capsule, so the ring and the bar read as one
    // surface. The FAB itself is solid orange inside it.
    return GlassSurface(
      tint: colors.navBar,
      borderRadius: const BorderRadius.all(Radius.circular(32)),
      padding: EdgeInsetsDirectional.all(ring),
      child: FloatingActionButton(
        onPressed: onPressed,
        tooltip: context.l10n.addHabit,
        backgroundColor: colors.primary,
        foregroundColor: colors.onPrimary,
        // The shadow is drawn around the ring, not inside it.
        elevation: 0,
        focusElevation: 0,
        hoverElevation: 0,
        highlightElevation: 0,
        shape: const CircleBorder(),
        // It does not fly between pages, and a Hero tag shared with another
        // button would throw during a transition.
        heroTag: null,
        child: const Icon(Icons.add, size: 28),
      ),
    );
  }
}

/// One tab: an icon with no visible label. The name is the tooltip and what a
/// screen reader says.
class _NavItem extends StatelessWidget {
  const new({
    required this.tab,
    required this.isSelected,
    required this.onTap,
    this.avatarKey,
    super.key,
  });

  final AppNavTab tab;
  final bool isSelected;
  final String? avatarKey;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final label = switch (tab) {
      AppNavTab.home => l10n.navHome,
      AppNavTab.habits => l10n.allHabitsTitle,
      AppNavTab.stats => l10n.statsTitle,
      AppNavTab.profile => l10n.navProfile,
    };

    return Semantics(
      container: true,
      button: true,
      selected: isSelected,
      label: label,
      child: Tooltip(
        message: label,
        // The label above already says it. Without this it is read twice.
        excludeFromSemantics: true,
        child: InkWell(
          onTap: onTap,
          customBorder: const StadiumBorder(),
          child: Center(
            child: switch (tab) {
              AppNavTab.home => _TabIcon(
                icon: isSelected ? Icons.home : Icons.home_outlined,
                isSelected: isSelected,
              ),
              AppNavTab.habits => _TabIcon(
                icon: isSelected ? Icons.assignment : Icons.assignment_outlined,
                isSelected: isSelected,
              ),
              AppNavTab.stats => _TabIcon(
                icon: isSelected
                    ? Icons.insert_chart
                    : Icons.insert_chart_outlined,
                isSelected: isSelected,
              ),
              // The picked avatar, else the person icon. A filled placeholder
              // circle looked like a second selected tab, so there is none.
              AppNavTab.profile =>
                AvatarPresets.assetOf(avatarKey) == null
                    ? _TabIcon(
                        icon: isSelected ? Icons.person : Icons.person_outline,
                        isSelected: isSelected,
                      )
                    : _TabAvatar(avatarKey: avatarKey, isSelected: isSelected),
            },
          ),
        ),
      ),
    );
  }
}

/// The avatar as a tab icon. Selected: a dark ring on the light circle. Not
/// selected: a thin light ring on the bar. So the state is not color alone.
class _TabAvatar extends StatelessWidget {
  const new({required this.avatarKey, required this.isSelected});

  final String? avatarKey;
  final bool isSelected;

  static const double _size = 30;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: DecoratedBox(
        key: ValueKey('$avatarKey-$isSelected'),
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(
            color: isSelected ? colors.onNavHighlight : colors.onNavBar,
            width: isSelected ? 2 : 1.5,
          ),
        ),
        child: ProfileAvatar(avatarKey: avatarKey, size: _size),
      ),
    );
  }
}

/// Selected: a filled shape on the circle. Both the shape of the icon and the
/// circle behind it change, so the state does not depend on color alone.
class _TabIcon extends StatelessWidget {
  const new({required this.icon, required this.isSelected});

  final IconData icon;
  final bool isSelected;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);

    return AnimatedSwitcher(
      duration: reduceMotion
          ? Duration.zero
          : const Duration(milliseconds: 200),
      child: Icon(
        icon,
        key: ValueKey(icon),
        size: 26,
        color: isSelected ? colors.onNavHighlight : colors.onNavBar,
      ),
    );
  }
}

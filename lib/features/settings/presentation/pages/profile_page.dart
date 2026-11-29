import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/l10n/locale_cubit.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/theme/theme_mode_cubit.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/page_header.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/pill_segmented_button.dart';
import 'package:evolo/core/widgets/profile_avatar_placeholder.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Each language is written in its own language, in every locale, so a user
/// who cannot read the current one still finds theirs. That is why these are
/// not ARB messages.
const _arabicName = 'العربية';
const _englishName = 'English';

const double _avatarSize = 96;

/// The profile tab: the avatar, the language and the theme.
///
/// Nothing is saved yet, so both choices reset when the app restarts. S11
/// adds saving, the name, the avatar picker and the other settings here.
///
/// There is nothing to load, so it has no loading, empty or error state.
class ProfilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final locale = context.watch<LocaleCubit>().state;
    final themeMode = context.watch<ThemeModeCubit>().state;

    return PageStatusBar(
      child: Scaffold(
        body: SafeArea(
          bottom: false,
          child: MaxContentWidth(
            child: SingleChildScrollView(
              padding: EdgeInsetsDirectional.only(
                // The SafeArea leaves the bottom open. The page scrolls behind
                // the bottom bar, and this lets its end rise above it.
                bottom: AppSpacing.s24 + MediaQuery.paddingOf(context).bottom,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  PageHeader(
                    title: l10n.navProfile,
                    trailing: kDebugMode ? const DevMenuButton() : null,
                  ),
                  const ProfileAvatarPlaceholder(size: _avatarSize).centered(),
                  AppSpacing.s32.vSpace,
                  _Section(
                    title: l10n.profileLanguage,
                    child: PillSegmentedButton<Locale>(
                      // Arabic first. Not a const map: `Locale` overrides
                      // `==`, which const map keys may not do.
                      options: {
                        const Locale('ar'): _arabicName,
                        const Locale('en'): _englishName,
                      },
                      selected: locale,
                      onChanged: context.read<LocaleCubit>().setLocale,
                    ),
                  ),
                  AppSpacing.s24.vSpace,
                  _Section(
                    title: l10n.profileAppearance,
                    child: PillSegmentedButton<ThemeMode>(
                      options: {
                        ThemeMode.light: l10n.themeLight,
                        ThemeMode.dark: l10n.themeDark,
                      },
                      selected: themeMode,
                      onChanged: context.read<ThemeModeCubit>().setMode,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// A title and the control under it.
class _Section extends StatelessWidget {
  const new({required this.title, required this.child});

  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Semantics(
            header: true,
            child: Text(title, style: context.textTheme.titleMedium),
          ),
          AppSpacing.s12.vSpace,
          child,
        ],
      ),
    );
  }
}

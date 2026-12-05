import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/theme/app_spacing.dart';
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

/// The profile tab: the avatar, the language and the theme. Both choices are
/// saved. The name, the avatar picker and the other settings come next.
///
/// The preferences are loaded before the app starts, so there is no loading or
/// empty state. A failed save shows a SnackBar.
class ProfilePage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<PreferencesCubit>().state;
    final preferences = context.read<PreferencesCubit>();

    return BlocListener<PreferencesCubit, PreferencesState>(
      listenWhen: (previous, current) =>
          current.saveFailure != null &&
          previous.saveFailure != current.saveFailure,
      listener: (context, _) => ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(SnackBar(content: Text(l10n.preferencesSaveError))),
      child: PageStatusBar(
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
                    const ProfileAvatarPlaceholder(size: _avatarSize)
                        .centered(),
                    AppSpacing.s32.vSpace,
                    _Section(
                      title: l10n.profileLanguage,
                      child: PillSegmentedButton<AppLanguage>(
                        // Arabic first.
                        options: const {
                          AppLanguage.arabic: _arabicName,
                          AppLanguage.english: _englishName,
                        },
                        selected: state.language,
                        onChanged: preferences.setLanguage,
                      ),
                    ),
                    AppSpacing.s24.vSpace,
                    _Section(
                      title: l10n.profileAppearance,
                      child: PillSegmentedButton<AppThemeMode>(
                        options: {
                          AppThemeMode.system: l10n.themeSystem,
                          AppThemeMode.light: l10n.themeLight,
                          AppThemeMode.dark: l10n.themeDark,
                        },
                        selected: state.preferences.themeMode,
                        onChanged: preferences.setThemeMode,
                      ),
                    ),
                  ],
                ),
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

import 'dart:async';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/pill_segmented_button.dart';
import 'package:evolo/core/widgets/profile_name_field.dart';
import 'package:evolo/features/habits/presentation/utils/week_start_weekday.dart';
import 'package:evolo/features/settings/presentation/widgets/export_data_section.dart';
import 'package:evolo/features/settings/presentation/widgets/licenses_tile.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_header.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Each language is written in its own language, in every locale, so a user
/// who cannot read the current one still finds theirs. That is why these are
/// not ARB messages.
const _arabicName = 'العربية';
const _englishName = 'English';

/// Each option is a sample of its own digits.
const _latinSample = '123';
const _arabicIndicSample = '١٢٣';

/// Any date with that weekday: 2024-01-01 is a Monday.
DateTime _sampleOf(WeekStart day) => DateTime(2024, 1, 1 + day.weekday.index);

/// The profile tab: the avatar (its choices open in a sheet) and the name
/// under it, then the preferences in a grouped card — the language, the
/// digits, the theme and the week start, each a one-tap light-chip choice.
/// Below them are the export of the user's data and the licenses, in cards
/// of their own.
///
/// The preferences are loaded before the app starts, so there is no loading or
/// empty state. A failed save shows a SnackBar. The export button needs an
/// `ExportCubit` above this page.
class ProfilePage extends StatelessWidget {
  const new({super.key});

  /// The large avatar at the top, for tests.
  static const ValueKey<String> largeAvatarKey =
      ProfileAvatarHeader.avatarWidgetKey;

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
                    AppSpacing.s16.vSpace,
                    ProfileAvatarHeader(
                      avatarKey: state.preferences.avatarKey,
                      onEdit: () => unawaited(showProfileAvatarSheet(context)),
                    ).centered(),
                    AppSpacing.s8.vSpace,
                    Padding(
                      padding: const EdgeInsetsDirectional.symmetric(
                        horizontal: AppSpacing.screen,
                      ),
                      child: ProfileNameField(
                        initialName: state.preferences.name ?? '',
                        onChanged: preferences.setName,
                        headerStyle: true,
                      ),
                    ),
                    AppSpacing.s24.vSpace,
                    _Group(
                      title: l10n.profilePreferences,
                      child: Column(
                        children: [
                          _SettingRow(
                            icon: Icons.language,
                            title: l10n.profileLanguage,
                            control: PillSegmentedButton<AppLanguage>(
                              // Arabic first.
                              options: const {
                                AppLanguage.arabic: _arabicName,
                                AppLanguage.english: _englishName,
                              },
                              selected: state.language,
                              onChanged: preferences.setLanguage,
                              lightChips: true,
                            ),
                          ),
                          // Only Arabic has a second set of digits.
                          _Reveal(
                            visible: state.language == AppLanguage.arabic,
                            child: Column(
                              children: [
                                const _RowDivider(),
                                _SettingRow(
                                  iconText: _latinSample,
                                  title: l10n.profileDigits,
                                  control: PillSegmentedButton<DigitStyle>(
                                    options: const {
                                      DigitStyle.latin: _latinSample,
                                      DigitStyle.arabicIndic:
                                          _arabicIndicSample,
                                    },
                                    selected: state.preferences.digitStyle,
                                    onChanged: preferences.setDigitStyle,
                                    lightChips: true,
                                  ),
                                ),
                              ],
                            ),
                          ),
                          const _RowDivider(),
                          _SettingRow(
                            icon: Icons.dark_mode_outlined,
                            title: l10n.profileAppearance,
                            control: PillSegmentedButton<AppThemeMode>(
                              options: {
                                AppThemeMode.system: l10n.themeSystem,
                                AppThemeMode.light: l10n.themeLight,
                                AppThemeMode.dark: l10n.themeDark,
                              },
                              selected: state.preferences.themeMode,
                              onChanged: preferences.setThemeMode,
                              lightChips: true,
                            ),
                          ),
                          const _RowDivider(),
                          _SettingRow(
                            icon: Icons.calendar_month_outlined,
                            title: l10n.profileWeekStart,
                            // The title is long, so its chips sit under it.
                            stacked: true,
                            control: PillSegmentedButton<WeekStart>(
                              options: {
                                for (final day in WeekStart.values)
                                  day: context.formatters.weekdayFull(
                                    _sampleOf(day),
                                  ),
                              },
                              selected: state.preferences.weekStart,
                              onChanged: preferences.setWeekStart,
                              lightChips: true,
                            ),
                          ),
                        ],
                      ),
                    ),
                    AppSpacing.s20.vSpace,
                    _Group(
                      title: l10n.profileData,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: AppSpacing.s12,
                        ),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            const _IconTile(icon: Icons.file_upload_outlined),
                            AppSpacing.s12.hSpace,
                            const ExportDataSection().expanded(),
                          ],
                        ),
                      ),
                    ),
                    AppSpacing.s20.vSpace,
                    _Group(
                      title: l10n.profileAbout,
                      child: const LicensesTile(),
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

/// Opens [child] from the top while fading it in, and the reverse to hide it.
/// Switches at once when motion is reduced.
class _Reveal extends StatelessWidget {
  const new({required this.visible, required this.child});

  final bool visible;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return TweenAnimationBuilder<double>(
      // No `begin`, so a page that opens with it visible does not animate.
      tween: Tween(end: visible ? 1 : 0),
      duration: MediaQuery.disableAnimationsOf(context)
          ? Duration.zero
          : AppMotion.reveal,
      curve: Curves.easeInOutCubic,
      child: child,
      builder: (context, progress, child) {
        // Fully closed: not in the tree, so screen readers skip it.
        if (!visible && progress == 0) return const SizedBox.shrink();

        return ClipRect(
          child: Align(
            alignment: AlignmentDirectional.topCenter,
            heightFactor: progress,
            child: IgnorePointer(
              ignoring: !visible,
              child: Opacity(opacity: progress, child: child),
            ),
          ),
        );
      },
    );
  }
}

/// A small muted heading over a white (dark: raised) rounded card.
class _Group extends StatelessWidget {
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
          Padding(
            padding: const EdgeInsetsDirectional.only(
              start: AppSpacing.s4,
              bottom: AppSpacing.s8,
            ),
            child: Semantics(
              header: true,
              child: Text(
                title,
                style: context.textTheme.bodySmall?.copyWith(
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          // Material, not a decorated box, so the licenses row's ink
          // splash paints on the card.
          Material(
            color: context.colors.surface,
            borderRadius: BorderRadius.circular(AppRadius.card),
            clipBehavior: Clip.antiAlias,
            child: Padding(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.s16,
              ),
              child: child,
            ),
          ),
        ],
      ),
    );
  }
}

/// The soft orange square that carries a row's icon (or a short text, for
/// the digits row, whose icon is its own sample).
class _IconTile extends StatelessWidget {
  const new({this.icon, this.text});

  final IconData? icon;
  final String? text;

  static const double size = 36;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    return Container(
      width: size,
      height: size,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: colors.tileOrange,
        borderRadius: BorderRadius.circular(AppSpacing.s12),
      ),
      child: icon != null
          ? Icon(icon, size: 20, color: colors.onTileOrange)
          : Text(
              text!,
              style: context.textTheme.bodySmall?.copyWith(
                fontWeight: FontWeight.w700,
                color: colors.onTileOrange,
              ),
            ),
    );
  }
}

/// One preference: its icon tile and title at the start, its chips at the
/// end. With [stacked] — or when the text is too large for one line — the
/// chips move under the title instead of squeezing it.
class _SettingRow extends StatelessWidget {
  const new({
    required this.title,
    required this.control,
    this.icon,
    this.iconText,
    this.stacked = false,
  });

  final String title;
  final Widget control;
  final IconData? icon;
  final String? iconText;
  final bool stacked;

  @override
  Widget build(BuildContext context) {
    final heading = Row(
      children: [
        _IconTile(icon: icon, text: iconText),
        AppSpacing.s12.hSpace,
        Text(title, style: context.textTheme.titleMedium).expanded(),
      ],
    );

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.s12),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final bigText = MediaQuery.textScalerOf(context).scale(1) > 1.2;
          if (stacked || bigText || constraints.maxWidth < 280) {
            return Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                heading,
                AppSpacing.s8.vSpace,
                Align(
                  alignment: AlignmentDirectional.centerEnd,
                  child: FittedBox(fit: BoxFit.scaleDown, child: control),
                ),
              ],
            );
          }
          return Row(
            children: [
              heading.expanded(),
              AppSpacing.s12.hSpace,
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: control,
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// The hairline between two rows of a card, starting after the icon tile.
class _RowDivider extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.only(
        start: _IconTile.size + AppSpacing.s12,
      ),
      child: Divider(
        height: 1,
        thickness: 1,
        color: context.colors.surfaceMuted,
      ),
    );
  }
}

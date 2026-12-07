import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/page_header.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/pill_segmented_button.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:evolo/features/habits/presentation/utils/week_start_weekday.dart';
import 'package:evolo/features/settings/presentation/widgets/export_data_section.dart';
import 'package:evolo/features/settings/presentation/widgets/licenses_tile.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
import 'package:flutter/foundation.dart';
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

const double _avatarSize = 96;

/// Any date with that weekday: 2024-01-01 is a Monday.
DateTime _sampleOf(WeekStart day) => DateTime(2024, 1, 1 + day.weekday.index);

/// The profile tab: the avatar and its picker, the name, the language, the
/// theme and the week start. Every choice is saved as it is made. Below them
/// are the export of the user's data and the licenses.
///
/// The preferences are loaded before the app starts, so there is no loading or
/// empty state. A failed save shows a SnackBar. The export button needs an
/// `ExportCubit` above this page.
class ProfilePage extends StatelessWidget {
  const new({super.key});

  /// The large avatar at the top, for tests.
  static const ValueKey<String> largeAvatarKey = ValueKey('profile-avatar');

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
                    SizedBox.square(
                      key: largeAvatarKey,
                      dimension: _avatarSize,
                      // A new avatar fades in over the old one.
                      child: AnimatedSwitcher(
                        duration: MediaQuery.disableAnimationsOf(context)
                            ? Duration.zero
                            : AppMotion.select,
                        child: ProfileAvatar(
                          key: ValueKey(state.preferences.avatarKey),
                          avatarKey: state.preferences.avatarKey,
                          size: _avatarSize,
                        ),
                      ),
                    ).centered(),
                    AppSpacing.s24.vSpace,
                    _Section(
                      title: l10n.profileAvatar,
                      child: ProfileAvatarPicker(
                        selectedKey: state.preferences.avatarKey,
                        onSelected: preferences.setAvatarKey,
                      ),
                    ),
                    AppSpacing.s24.vSpace,
                    _Section(
                      title: l10n.profileName,
                      child: _NameField(
                        initialName: state.preferences.name ?? '',
                        onChanged: preferences.setName,
                      ),
                    ),
                    AppSpacing.s24.vSpace,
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
                    // Only Arabic has a second set of digits.
                    _Reveal(
                      visible: state.language == AppLanguage.arabic,
                      child: Padding(
                        padding: const EdgeInsetsDirectional.only(
                          top: AppSpacing.s24,
                        ),
                        child: _Section(
                          title: l10n.profileDigits,
                          child: PillSegmentedButton<DigitStyle>(
                            options: const {
                              DigitStyle.latin: _latinSample,
                              DigitStyle.arabicIndic: _arabicIndicSample,
                            },
                            selected: state.preferences.digitStyle,
                            onChanged: preferences.setDigitStyle,
                          ),
                        ),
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
                    AppSpacing.s24.vSpace,
                    _Section(
                      title: l10n.profileWeekStart,
                      child: PillSegmentedButton<WeekStart>(
                        options: {
                          for (final day in WeekStart.values)
                            day: context.formatters.weekdayFull(_sampleOf(day)),
                        },
                        selected: state.preferences.weekStart,
                        onChanged: preferences.setWeekStart,
                      ),
                    ),
                    AppSpacing.s24.vSpace,
                    _Section(
                      title: l10n.profileData,
                      child: const ExportDataSection(),
                    ),
                    AppSpacing.s24.vSpace,
                    _Section(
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

/// The optional name. Each change is saved at once (at most 30 characters
/// into a local database), so nothing typed is lost if the app is closed
/// while the field still has focus.
///
/// The field owns its text. The cubit keeps the trimmed name, and putting that
/// back into the field would move the caret and eat the space the user types
/// between two words, so the saved name is only read for the first value.
class _NameField extends StatefulWidget {
  const new({required this.initialName, required this.onChanged});

  final String initialName;
  final ValueChanged<String> onChanged;

  @override
  State<_NameField> createState() => _NameFieldState();
}

class _NameFieldState extends State<_NameField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final text = _controller.text;
    // The text is not state of the cubit (only the saved name is), so the
    // rule is asked here. It is the same rule the repository enforces.
    final tooLong =
        UserPreferences.validateName(text) == ValidationReason.nameTooLong;

    // The visible title sits above the field, so the field gets its name for
    // screen readers here.
    return Semantics(
      label: l10n.profileName,
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.words,
        keyboardType: TextInputType.name,
        // By the language of what is typed (null while it has no letters yet:
        // then the app's own direction applies).
        textDirection: text.detectedTextDirection,
        // A tap anywhere else, the bottom bar included, closes the keyboard.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onChanged: (value) {
          setState(() {});
          widget.onChanged(value);
        },
        decoration: InputDecoration(
          hintText: l10n.profileNameHint,
          errorText: tooLong
              ? context.formatters.digits(
                  l10n.profileNameTooLongError(UserPreferences.maxNameLength),
                )
              : null,
          // The counter is app text, so it follows the digit choice. The name
          // itself never goes through `digits()`.
          counter: Text(
            context.formatters.digits(
              l10n.profileNameCounter(
                UserPreferences.nameLength(text),
                UserPreferences.maxNameLength,
              ),
            ),
            style: context.textTheme.bodySmall?.copyWith(
              color: tooLong ? colors.error : colors.textSecondary,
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

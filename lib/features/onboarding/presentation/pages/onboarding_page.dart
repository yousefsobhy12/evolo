import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/evolo_button.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:evolo/core/widgets/pill_segmented_button.dart';
import 'package:evolo/features/onboarding/presentation/widgets/onboarding_dots.dart';
import 'package:evolo/features/onboarding/presentation/widgets/onboarding_intro.dart';
import 'package:evolo/features/onboarding/presentation/widgets/onboarding_profile.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The first thing a new user sees: three intro pages in a PageView, in the
/// spirit of the Tangerine reference (one flat illustration, one title, one
/// line per page), drawn from Evolo's own tokens and icons.
///
/// Page 1: forming habits. Page 2: tracking streaks and stats. Page 3:
/// reminders (variant A) or a name and an avatar (variant B), switched by
/// the temporary A/B toggle on that page — remove the toggle with the
/// losing variant once Yousef picks one. The notification permission is
/// never asked here — it is asked when the reminder switch is turned on in
/// the habit form (S10). The preferences cubit lives above the whole app.
///
/// The page index is local UI state: there is no OnboardingCubit, because
/// nothing here needs to survive the page or be shared. The name and the
/// avatar (variant B) save through the PreferencesCubit as they are picked,
/// like on the profile page.
class OnboardingPage extends StatefulWidget {
  const new({super.key});

  /// The Next button (pages 1-2), for tests.
  static const ValueKey<String> nextButtonKey = ValueKey('onboardingNext');

  /// The Start button (page 3), for tests.
  static const ValueKey<String> startButtonKey = ValueKey('onboardingStart');

  /// The Skip button (pages 1-2), for tests.
  static const ValueKey<String> skipButtonKey = ValueKey('onboardingSkip');

  /// The temporary A/B switch on the last page, for tests.
  static const ValueKey<String> variantToggleKey = ValueKey(
    'onboardingVariantToggle',
  );

  static const int pageCount = 3;

  @override
  State<OnboardingPage> createState() => _OnboardingPageState();
}

// TODO(S12): temporary — remove the toggle and the losing variant once
// Yousef picks one.
/// The two versions of the last onboarding page, for comparison.
enum _LastPageVariant { intro, profile }

class _OnboardingPageState extends State<OnboardingPage> {
  late final PageController _pages;
  int _page = 0;

  /// Which version of the last page is shown. In memory only, never saved:
  /// it only exists so the two variants can be compared on the emulator.
  _LastPageVariant _variant = _LastPageVariant.intro;

  @override
  void initState() {
    super.initState();
    _pages = PageController();
  }

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  bool get _isLast => _page == OnboardingPage.pageCount - 1;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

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
            child: MaxContentWidth(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // A fixed height, so the pages do not jump when Skip
                  // disappears on the last page.
                  SizedBox(
                    height: 48,
                    child: _isLast
                        ? null
                        : Align(
                            alignment: AlignmentDirectional.centerEnd,
                            child: TextButton(
                              key: OnboardingPage.skipButtonKey,
                              onPressed: () => _finish(context),
                              child: Text(l10n.onboardingSkip),
                            ),
                          ),
                  ),
                  Expanded(
                    child: PageView(
                      controller: _pages,
                      onPageChanged: (index) => setState(() => _page = index),
                      children: [
                        OnboardingIntro(
                          icon: Icons.eco,
                          accentA: colors.tileGreen,
                          accentB: colors.tilePink,
                          title: l10n.onboardingPage1Title,
                          body: l10n.onboardingPage1Body,
                        ),
                        OnboardingIntro(
                          icon: Icons.local_fire_department,
                          accentA: colors.tileOrange,
                          accentB: colors.tileGreen,
                          title: l10n.onboardingPage2Title,
                          body: l10n.onboardingPage2Body,
                        ),
                        _buildLastPage(context),
                      ],
                    ),
                  ),
                  OnboardingDots(
                    count: OnboardingPage.pageCount,
                    current: _page,
                  ).centered(),
                  AppSpacing.s16.vSpace,
                  Padding(
                    padding: const EdgeInsetsDirectional.symmetric(
                      horizontal: AppSpacing.screen,
                    ),
                    child: _isLast
                        ? EvoloButton(
                            key: OnboardingPage.startButtonKey,
                            label: l10n.onboardingStart,
                            onPressed: () => _finish(context),
                          )
                        : EvoloButton(
                            key: OnboardingPage.nextButtonKey,
                            label: l10n.onboardingNext,
                            // animateToPage asserts on a zero duration, so
                            // reduced motion jumps instead of animating.
                            onPressed: () =>
                                MediaQuery.disableAnimationsOf(context)
                                ? _pages.jumpToPage(_page + 1)
                                : _pages.animateToPage(
                                    _page + 1,
                                    duration: AppMotion.reveal,
                                    curve: Curves.easeInOutCubic,
                                  ),
                          ),
                  ),
                  AppSpacing.s24.vSpace,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// The last page with its variant switch. The switch sits on top in both
  /// variants, so it never moves when the variant changes.
  Widget _buildLastPage(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;

    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: Column(
        children: [
          AppSpacing.s16.vSpace,
          // TODO(S12): temporary comparison scaffolding — remove this
          // switch together with the losing variant once Yousef picks one.
          // 'A' and 'B' are variant labels, not translated text.
          PillSegmentedButton<_LastPageVariant>(
            key: OnboardingPage.variantToggleKey,
            options: const {
              _LastPageVariant.intro: 'A',
              _LastPageVariant.profile: 'B',
            },
            selected: _variant,
            onChanged: (variant) => setState(() => _variant = variant),
          ),
          if (_variant == _LastPageVariant.intro)
            OnboardingIntroContent(
              icon: Icons.notifications_active,
              accentA: colors.tilePink,
              accentB: colors.tileOrange,
              title: l10n.onboardingPage3Title,
              body: l10n.onboardingPage3Body,
            )
          else
            const OnboardingProfileContent(),
        ],
      ),
    );
  }

  /// Marks onboarding as seen, then opens Today. If the save fails the
  /// choice stays unsaved (a SnackBar shows it above), so the user stays
  /// here and the next start shows onboarding again instead of pretending
  /// it is done.
  Future<void> _finish(BuildContext context) async {
    final preferences = context.read<PreferencesCubit>();
    await preferences.markOnboardingSeen();
    if (!context.mounted) return;
    if (preferences.state.saveFailure != null) return;
    context.go(AppRoutes.today);
  }
}

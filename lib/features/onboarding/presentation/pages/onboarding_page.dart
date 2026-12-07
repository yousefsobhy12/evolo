import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/evolo_button.dart';
import 'package:evolo/core/widgets/max_content_width.dart';
import 'package:evolo/core/widgets/page_status_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The first thing a new user sees.
///
/// Part 1 only: a placeholder with a title, a short introduction and a
/// Continue button. It deliberately asks nothing and offers no choice yet:
/// the full three screens are Part 2, and whether the last one asks for a
/// name and an avatar is decided there, not here. The notification
/// permission is never asked here — it is asked when the reminder switch is
/// turned on in the habit form (S10). The preferences cubit lives above
/// the whole app.
class OnboardingPage extends StatelessWidget {
  const new({super.key});

  /// The Continue button, for tests.
  static const ValueKey<String> continueButtonKey = ValueKey(
    'onboardingContinue',
  );

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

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
              child: SingleChildScrollView(
                padding: const EdgeInsetsDirectional.symmetric(
                  horizontal: AppSpacing.screen,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    AppSpacing.s32.vSpace,
                    Text(
                      l10n.onboardingTitle,
                      style: context.textTheme.headlineLarge,
                      textAlign: TextAlign.center,
                    ),
                    AppSpacing.s16.vSpace,
                    Text(
                      l10n.onboardingMessage,
                      style: context.textTheme.bodyLarge,
                      textAlign: TextAlign.center,
                    ),
                    AppSpacing.s32.vSpace,
                    EvoloButton(
                      key: continueButtonKey,
                      label: l10n.onboardingContinue,
                      onPressed: () => _finish(context),
                    ),
                    AppSpacing.s24.vSpace,
                  ],
                ),
              ),
            ),
          ),
        ),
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

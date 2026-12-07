import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/features/onboarding/presentation/widgets/onboarding_illustration.dart';
import 'package:material_ui/material_ui.dart';

/// One intro page of onboarding: a flat illustration, a title and one line
/// of body text. The text carries the meaning; the illustration is
/// decoration.
class OnboardingIntro extends StatelessWidget {
  const new({
    required this.icon,
    required this.accentA,
    required this.accentB,
    required this.title,
    required this.body,
    super.key,
  });

  final IconData icon;
  final Color accentA;
  final Color accentB;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return SingleChildScrollView(
      padding: const EdgeInsetsDirectional.symmetric(
        horizontal: AppSpacing.screen,
      ),
      child: OnboardingIntroContent(
        icon: icon,
        accentA: accentA,
        accentB: accentB,
        title: title,
        body: body,
      ),
    );
  }
}

/// The same content without the scroll: the last page wraps it in its own
/// scroll view together with the variant switch.
class OnboardingIntroContent extends StatelessWidget {
  const new({
    required this.icon,
    required this.accentA,
    required this.accentB,
    required this.title,
    required this.body,
    super.key,
  });

  final IconData icon;
  final Color accentA;
  final Color accentB;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        AppSpacing.s24.vSpace,
        OnboardingIllustration(icon: icon, accentA: accentA, accentB: accentB),
        AppSpacing.s32.vSpace,
        Semantics(
          header: true,
          child: Text(
            title,
            style: context.textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
        ),
        AppSpacing.s16.vSpace,
        Text(
          body,
          style: context.textTheme.bodyLarge?.copyWith(
            color: context.colors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        AppSpacing.s24.vSpace,
      ],
    );
  }
}

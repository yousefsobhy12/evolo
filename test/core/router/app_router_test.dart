import 'package:evolo/core/router/app_router.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('onboardingRedirect', () {
    test('a first start goes to onboarding from any page', () {
      for (final location in [
        AppRoutes.today,
        AppRoutes.allHabits,
        AppRoutes.stats,
        AppRoutes.profile,
        AppRoutes.newHabit,
        AppRoutes.habitDetails('abc'),
        '/nope',
      ]) {
        expect(
          onboardingRedirect(seen: false, location: location),
          AppRoutes.onboarding,
          reason: location,
        );
      }
    });

    test('stays on onboarding while it is not seen', () {
      expect(
        onboardingRedirect(seen: false, location: AppRoutes.onboarding),
        isNull,
      );
    });

    test('a seen user leaves onboarding for Today', () {
      expect(
        onboardingRedirect(seen: true, location: AppRoutes.onboarding),
        AppRoutes.today,
      );
    });

    test('a seen user stays where they are', () {
      for (final location in [
        AppRoutes.today,
        AppRoutes.allHabits,
        AppRoutes.stats,
        AppRoutes.profile,
      ]) {
        expect(
          onboardingRedirect(seen: true, location: location),
          isNull,
          reason: location,
        );
      }
    });
  });
}

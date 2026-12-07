import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_router.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_preferences_repository.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  late FakePreferencesRepository repository;
  late PreferencesCubit cubit;

  setUp(() {
    repository = FakePreferencesRepository();
    cubit = PreferencesCubit(repository, deviceLocale: const Locale('en'));
    addTearDown(cubit.close);
  });

  GoRouter buildRouter() => GoRouter(
    initialLocation: AppRoutes.onboarding,
    redirect: (context, state) => onboardingRedirect(
      seen: cubit.state.preferences.onboardingSeen,
      location: state.uri.path,
    ),
    routes: [
      GoRoute(
        path: AppRoutes.onboarding,
        builder: (context, state) => BlocProvider.value(
          value: cubit,
          child: const OnboardingPage(),
        ),
      ),
      GoRoute(
        path: AppRoutes.today,
        builder: (context, state) =>
            const Scaffold(body: Center(child: Text('Today'))),
      ),
    ],
  );

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) async {
    await pumpApp(
      tester,
      router: buildRouter(),
      locale: locale,
      brightness: brightness,
      textScale: textScale,
    );
    await tester.pumpAndSettle();
  }

  testWidgets('shows the title, a message and Continue in English', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.text('Welcome to Evolo'), findsOneWidget);
    expect(
      find.text('Build small habits, one day at a time.'),
      findsOneWidget,
    );
    expect(find.text('Continue'), findsOneWidget);
  });

  testWidgets('shows them in Arabic', (tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(find.text('أهلاً بك في Evolo'), findsOneWidget);
    expect(find.text('ابنِ عادات صغيرة، يومًا بعد يوم.'), findsOneWidget);
    expect(find.text('متابعة'), findsOneWidget);
  });

  testWidgets('at 360 with large text in Arabic dark it does not overflow', (
    tester,
  ) async {
    await pump(
      tester,
      locale: const Locale('ar'),
      brightness: Brightness.dark,
      textScale: 1.5,
    );

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Continue marks onboarding seen and opens Today', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(OnboardingPage.continueButtonKey));
    await tester.pumpAndSettle();

    expect(repository.stored.onboardingSeen, isTrue);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('a failed save stays on onboarding and shows an error', (
    tester,
  ) async {
    repository.failure = const DatabaseFailure();
    await pump(tester);

    await tester.tap(find.byKey(OnboardingPage.continueButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repository.stored.onboardingSeen, isFalse);
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.text("Couldn't save your choice"), findsOneWidget);
  });
}

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_router.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:evolo/features/onboarding/presentation/widgets/onboarding_dots.dart';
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
        builder: (context, state) =>
            BlocProvider.value(value: cubit, child: const OnboardingPage()),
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
    bool disableAnimations = false,
  }) async {
    await pumpApp(
      tester,
      router: buildRouter(),
      locale: locale,
      brightness: brightness,
      textScale: textScale,
      disableAnimations: disableAnimations,
    );
    await tester.pumpAndSettle();
  }

  /// Taps Next [times] and waits for each page change.
  Future<void> nextTimes(WidgetTester tester, int times) async {
    for (var i = 0; i < times; i++) {
      await tester.tap(find.byKey(OnboardingPage.nextButtonKey));
      await tester.pumpAndSettle();
    }
  }

  double dotWidth(WidgetTester tester, int index) =>
      tester.getSize(find.byKey(OnboardingDots.dotKey(index))).width;

  testWidgets('shows the first page with Next and Skip in English', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.text('Form habits that last'), findsOneWidget);
    expect(find.text('Small steps, one day at a time.'), findsOneWidget);
    expect(find.text('Next'), findsOneWidget);
    expect(find.text('Skip'), findsOneWidget);
    expect(dotWidth(tester, 0), 24);
    expect(dotWidth(tester, 1), 8);
    expect(dotWidth(tester, 2), 8);
  });

  testWidgets('shows the first page in Arabic', (tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(find.text('ابنِ عادات تدوم'), findsOneWidget);
    expect(find.text('خطوات صغيرة كل يوم، حتى تصبح عادة.'), findsOneWidget);
    expect(find.text('التالي'), findsOneWidget);
    expect(find.text('تخطي'), findsOneWidget);
  });

  testWidgets('Next moves through the pages and the dots follow', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(OnboardingPage.nextButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Track and be aware'), findsOneWidget);
    expect(find.text('Form habits that last'), findsNothing);
    expect(dotWidth(tester, 0), 8);
    expect(dotWidth(tester, 1), 24);

    await tester.tap(find.byKey(OnboardingPage.nextButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Easy reminders'), findsOneWidget);
    expect(find.text('Get started'), findsOneWidget);
    expect(find.text('Next'), findsNothing);
    expect(find.text('Skip'), findsNothing);
    expect(dotWidth(tester, 2), 24);
  });

  testWidgets('swiping moves to the next page', (tester) async {
    await pump(tester);

    await tester.drag(find.byType(PageView), const Offset(-300, 0));
    await tester.pumpAndSettle();

    expect(find.text('Track and be aware'), findsOneWidget);
  });

  testWidgets('Skip on the first page marks onboarding seen and opens Today', (
    tester,
  ) async {
    await pump(tester);

    await tester.tap(find.byKey(OnboardingPage.skipButtonKey));
    await tester.pumpAndSettle();

    expect(repository.stored.onboardingSeen, isTrue);
    expect(find.byType(OnboardingPage), findsNothing);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Skip on the second page does the same', (tester) async {
    await pump(tester);
    await nextTimes(tester, 1);

    await tester.tap(find.byKey(OnboardingPage.skipButtonKey));
    await tester.pumpAndSettle();

    expect(repository.stored.onboardingSeen, isTrue);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets('Start on the last page marks onboarding seen and opens Today', (
    tester,
  ) async {
    await pump(tester);
    await nextTimes(tester, 2);

    await tester.tap(find.byKey(OnboardingPage.startButtonKey));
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
    await nextTimes(tester, 2);

    await tester.tap(find.byKey(OnboardingPage.startButtonKey));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(repository.stored.onboardingSeen, isFalse);
    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(find.text('Easy reminders'), findsOneWidget);
    expect(find.text("Couldn't save your choice"), findsOneWidget);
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

    // Every page, including the last one, at the hardest size.
    await nextTimes(tester, 2);

    expect(find.byType(OnboardingPage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('with reduced motion Next still moves to the next page', (
    tester,
  ) async {
    await pump(tester, disableAnimations: true);

    await tester.tap(find.byKey(OnboardingPage.nextButtonKey));
    await tester.pumpAndSettle();

    expect(find.text('Track and be aware'), findsOneWidget);
  });
}

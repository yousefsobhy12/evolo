import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/router/app_router.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/features/onboarding/presentation/pages/onboarding_page.dart';
import 'package:evolo/features/onboarding/presentation/widgets/onboarding_dots.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_header.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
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

  testWidgets('the language and theme buttons are on every page', (
    tester,
  ) async {
    await pump(tester);

    expect(find.byKey(OnboardingPage.languageButtonKey), findsOneWidget);
    expect(find.byKey(OnboardingPage.themeButtonKey), findsOneWidget);

    await nextTimes(tester, 1);
    expect(find.byKey(OnboardingPage.languageButtonKey), findsOneWidget);
    expect(find.byKey(OnboardingPage.themeButtonKey), findsOneWidget);

    await nextTimes(tester, 1);
    expect(find.byKey(OnboardingPage.languageButtonKey), findsOneWidget);
    expect(find.byKey(OnboardingPage.themeButtonKey), findsOneWidget);
  });

  testWidgets('the language button switches language and saves it', (
    tester,
  ) async {
    // The cubit starts on the device language, English here, so the button
    // offers Arabic.
    await pump(tester);

    expect(find.text('عربي'), findsOneWidget);

    await tester.tap(find.byKey(OnboardingPage.languageButtonKey));
    await tester.pumpAndSettle();

    expect(repository.stored.language, AppLanguage.arabic);
    expect(cubit.state.language, AppLanguage.arabic);
    // The button now offers the way back.
    expect(find.text('EN'), findsOneWidget);
    // This harness keeps the MaterialApp locale fixed, so the page text
    // stays English here; the live switch is covered in app_test.dart.
    expect(find.text('Form habits that last'), findsOneWidget);

    await tester.tap(find.byKey(OnboardingPage.languageButtonKey));
    await tester.pumpAndSettle();

    expect(repository.stored.language, AppLanguage.english);
    expect(cubit.state.language, AppLanguage.english);
    expect(find.text('عربي'), findsOneWidget);
  });

  testWidgets('the theme button cycles through the modes and saves them', (
    tester,
  ) async {
    await pump(tester);

    // The default is System.
    expect(cubit.state.preferences.themeMode, AppThemeMode.system);
    expect(find.byIcon(Icons.brightness_auto), findsOneWidget);

    await tester.tap(find.byKey(OnboardingPage.themeButtonKey));
    await tester.pumpAndSettle();
    expect(repository.stored.themeMode, AppThemeMode.light);
    expect(cubit.state.preferences.themeMode, AppThemeMode.light);
    expect(find.byIcon(Icons.light_mode), findsOneWidget);

    await tester.tap(find.byKey(OnboardingPage.themeButtonKey));
    await tester.pumpAndSettle();
    expect(repository.stored.themeMode, AppThemeMode.dark);
    expect(cubit.state.preferences.themeMode, AppThemeMode.dark);
    expect(find.byIcon(Icons.dark_mode), findsOneWidget);

    await tester.tap(find.byKey(OnboardingPage.themeButtonKey));
    await tester.pumpAndSettle();
    expect(repository.stored.themeMode, AppThemeMode.system);
    expect(cubit.state.preferences.themeMode, AppThemeMode.system);
    expect(find.byIcon(Icons.brightness_auto), findsOneWidget);
  });

  testWidgets(
    'in Arabic the switches sit at the start side and Skip at the end',
    (tester) async {
      await pump(tester, locale: const Locale('ar'));

      final languageLeft = tester
          .getTopLeft(find.byKey(OnboardingPage.languageButtonKey))
          .dx;
      final skipLeft = tester
          .getTopLeft(find.byKey(OnboardingPage.skipButtonKey))
          .dx;
      // RTL: the start side is the right, so the switches are right of Skip.
      expect(languageLeft, greaterThan(skipLeft));
    },
  );

  testWidgets(
    'the top row at 360 with large text in Arabic dark does not overflow',
    (tester) async {
      await pump(
        tester,
        locale: const Locale('ar'),
        brightness: Brightness.dark,
        textScale: 1.5,
      );

      expect(find.byKey(OnboardingPage.languageButtonKey), findsOneWidget);
      expect(find.byKey(OnboardingPage.themeButtonKey), findsOneWidget);
      await nextTimes(tester, 1);
      expect(find.byKey(OnboardingPage.languageButtonKey), findsOneWidget);
      expect(find.byKey(OnboardingPage.themeButtonKey), findsOneWidget);
      await nextTimes(tester, 1);
      expect(find.byKey(OnboardingPage.languageButtonKey), findsOneWidget);
      expect(find.byKey(OnboardingPage.themeButtonKey), findsOneWidget);

      expect(tester.takeException(), isNull);
    },
  );

  /// Goes to the last page and switches to variant B.
  Future<void> openVariantB(WidgetTester tester) async {
    await nextTimes(tester, 2);
    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();
  }

  testWidgets('the last page switches between the two variants', (
    tester,
  ) async {
    await pump(tester);
    await nextTimes(tester, 2);

    // Variant A by default: the reminders intro, no name field.
    expect(find.text('Easy reminders'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);

    await tester.tap(find.text('B'));
    await tester.pumpAndSettle();

    expect(find.text('Make it yours'), findsOneWidget);
    expect(find.byType(TextField), findsOneWidget);
    expect(find.byKey(ProfileAvatarHeader.editButtonKey), findsOneWidget);
    expect(find.text('Easy reminders'), findsNothing);

    await tester.tap(find.text('A'));
    await tester.pumpAndSettle();

    expect(find.text('Easy reminders'), findsOneWidget);
    expect(find.byType(TextField), findsNothing);
  });

  testWidgets('a name typed in variant B is saved', (tester) async {
    await pump(tester);
    await openVariantB(tester);

    await tester.enterText(find.byType(TextField), 'يوسف');
    await tester.pump();
    // A focused field blinks forever, which pumpAndSettle cannot wait for.
    FocusManager.instance.primaryFocus?.unfocus();
    await tester.pump();

    expect(repository.stored.name, 'يوسف');
  });

  testWidgets('an avatar picked in variant B is saved', (tester) async {
    await pump(tester);
    await openVariantB(tester);

    await tester.tap(find.byKey(ProfileAvatarHeader.editButtonKey));
    await tester.pumpAndSettle();
    await tester.tap(find.byKey(ProfileAvatarPicker.optionKey('preset:03')));
    await tester.pump();
    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(repository.stored.avatarKey, 'preset:03');
  });

  testWidgets('Start in variant B without a name keeps no name', (
    tester,
  ) async {
    await pump(tester);
    await openVariantB(tester);

    await tester.tap(find.byKey(OnboardingPage.startButtonKey));
    await tester.pumpAndSettle();

    expect(repository.stored.onboardingSeen, isTrue);
    expect(repository.stored.name, isNull);
    expect(find.text('Today'), findsOneWidget);
  });

  testWidgets(
    'variant B at 360 with large text in Arabic dark does not overflow',
    (tester) async {
      await pump(
        tester,
        locale: const Locale('ar'),
        brightness: Brightness.dark,
        textScale: 1.5,
      );
      await openVariantB(tester);

      expect(find.byType(OnboardingPage), findsOneWidget);
      expect(tester.takeException(), isNull);
    },
  );
}

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/presentation/pages/profile_page.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_header.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/fake_preferences_repository.dart';
import '../../../../helpers/mock_export_cubit.dart';

void main() {
  late FakePreferencesRepository repository;
  late PreferencesCubit cubit;
  late MockExportCubit exportCubit;

  /// The real cubit driving a real app, like `EvoloApp`, so a tap is seen
  /// all the way to the screen. `pumpApp` cannot do this: its language and
  /// theme are fixed.
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    AppThemeMode themeMode = AppThemeMode.light,
    double textScale = 1,
    String? name,
    String? avatarKey,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    repository = FakePreferencesRepository(
      UserPreferences(
        language: locale.languageCode == 'ar'
            ? AppLanguage.arabic
            : AppLanguage.english,
        themeMode: themeMode,
        name: name,
        avatarKey: avatarKey,
      ),
    );
    cubit = PreferencesCubit(repository, deviceLocale: locale);
    exportCubit = mockExportCubit();
    addTearDown(cubit.close);
    await cubit.load();

    await tester.pumpWidget(
      BlocProvider.value(
        value: cubit,
        child: BlocBuilder<PreferencesCubit, PreferencesState>(
          builder: (context, state) => MaterialApp(
            locale: state.locale,
            supportedLocales: AppLocalizations.supportedLocales,
            localizationsDelegates: const [
              AppLocalizations.delegate,
              ...GlobalMaterialLocalizations.delegates,
            ],
            theme: AppTheme.light(state.locale),
            darkTheme: AppTheme.dark(state.locale),
            themeMode: state.themeMode,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context)
                  .copyWith(textScaler: TextScaler.linear(textScale)),
              child: child!,
            ),
            home: BlocProvider<ExportCubit>.value(
              value: exportCubit,
              child: const ProfilePage(),
            ),
          ),
        ),
      ),
    );
    await tester.pumpAndSettle();
  }

  BuildContext pageContext(WidgetTester tester) =>
      tester.element(find.byType(Scaffold));

  Set<T> selectionOf<T>(WidgetTester tester) => tester
      .widget<SegmentedButton<T>>(find.byType(SegmentedButton<T>))
      .selected;

  group('content', () {
    testWidgets('shows the title, a large avatar and both choices', (
      tester,
    ) async {
      await pump(tester);

      for (final text in [
        'Profile',
        'Language',
        'العربية',
        'English',
        'Appearance',
        'System',
        'Light',
        'Dark',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        tester.getSize(find.byKey(ProfilePage.largeAvatarKey)),
        const Size.square(96),
      );
    });

    testWidgets('in Arabic, each language keeps its own name', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      for (final text in [
        'البروفايل',
        'اللغة',
        'العربية',
        'English',
        'المظهر',
        'النظام',
        'فاتح',
        'داكن',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
    });

    testWidgets('debug builds have the dev menu here', (tester) async {
      // Tests run in debug mode.
      await pump(tester);

      expect(find.byType(DevMenuButton), findsOneWidget);
    });

    testWidgets('the section titles are headings', (tester) async {
      await pump(tester);

      for (final title in ['Language', 'Appearance']) {
        final semantics = tester.widget<Semantics>(
          find
              .ancestor(of: find.text(title), matching: find.byType(Semantics))
              .first,
        );
        expect(semantics.properties.header, isTrue, reason: title);
      }
    });

    testWidgets('the selected segments follow the cubit', (tester) async {
      await pump(
        tester,
        locale: const Locale('ar'),
        themeMode: AppThemeMode.dark,
      );

      expect(selectionOf<AppLanguage>(tester), {AppLanguage.arabic});
      expect(selectionOf<AppThemeMode>(tester), {AppThemeMode.dark});
    });
  });

  group('changing', () {
    testWidgets('picking Arabic turns the page to RTL', (tester) async {
      await pump(tester);

      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();

      expect(cubit.state.locale, const Locale('ar'));
      expect(find.text('اللغة'), findsOneWidget);
      expect(Directionality.of(pageContext(tester)), TextDirection.rtl);
    });

    testWidgets('picking English turns it back to LTR', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(cubit.state.locale, const Locale('en'));
      expect(find.text('Language'), findsOneWidget);
      expect(Directionality.of(pageContext(tester)), TextDirection.ltr);
    });

    testWidgets('the theme goes to dark and back', (tester) async {
      await pump(tester);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(cubit.state.themeMode, ThemeMode.dark);
      expect(Theme.of(pageContext(tester)).brightness, Brightness.dark);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(cubit.state.themeMode, ThemeMode.light);
      expect(Theme.of(pageContext(tester)).brightness, Brightness.light);
    });

    testWidgets('picking System saves it', (tester) async {
      await pump(tester);

      await tester.tap(find.text('System'));
      await tester.pumpAndSettle();

      expect(repository.stored.themeMode, AppThemeMode.system);
      expect(cubit.state.themeMode, ThemeMode.system);
    });

    testWidgets('a failed save is reported', (tester) async {
      await pump(tester);
      repository.failure = const DatabaseFailure();

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(find.text("Couldn't save your choice"), findsOneWidget);
    });
  });

  group('avatar', () {
    final editButton = find.byKey(ProfileAvatarHeader.editButtonKey);

    Future<void> openSheet(WidgetTester tester) async {
      await tester.tap(editButton);
      await tester.pumpAndSettle();
    }

    Future<void> choose(WidgetTester tester, String? key) async {
      if (find.byType(ProfileAvatarPicker).evaluate().isEmpty) {
        await openSheet(tester);
      }
      await tester.tap(find.byKey(ProfileAvatarPicker.optionKey(key)));
      await tester.pumpAndSettle();
    }

    String? shown(WidgetTester tester) => tester
        .widget<ProfileAvatar>(
          find.descendant(
            of: find.byKey(ProfilePage.largeAvatarKey),
            matching: find.byType(ProfileAvatar),
          ),
        )
        .avatarKey;

    testWidgets('the choices are not on the page, only an edit button', (
      tester,
    ) async {
      await pump(tester);

      expect(find.byType(ProfileAvatarPicker), findsNothing);
      expect(editButton, findsOneWidget);
    });

    testWidgets('the edit button opens a sheet with 13 options', (
      tester,
    ) async {
      await pump(tester);

      await openSheet(tester);

      expect(find.text('Avatar'), findsOneWidget);
      expect(find.byType(ProfileAvatarPicker), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('avatar-option-'),
        ),
        findsNWidgets(13),
      );
    });

    testWidgets('the sheet is glass with a top-only radius', (tester) async {
      await pump(tester);

      await openSheet(tester);

      final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(
        surface.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(AppRadius.glass)),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('tapping the picture opens it too', (tester) async {
      await pump(tester);

      await tester.tap(find.byKey(ProfilePage.largeAvatarKey));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileAvatarPicker), findsOneWidget);
    });

    testWidgets('Done closes the sheet', (tester) async {
      await pump(tester);
      await openSheet(tester);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(find.byType(ProfileAvatarPicker), findsNothing);
    });

    testWidgets('the button has a name for screen readers', (tester) async {
      final semantics = tester.ensureSemantics();
      await pump(tester);

      expect(find.bySemanticsLabel('Edit avatar'), findsOneWidget);
      semantics.dispose();
    });

    testWidgets('starts with no avatar', (tester) async {
      await pump(tester);

      expect(shown(tester), isNull);
    });

    testWidgets('shows the saved avatar', (tester) async {
      await pump(tester, avatarKey: 'preset:05');

      expect(shown(tester), 'preset:05');
    });

    testWidgets('the sheet opens on the saved avatar', (tester) async {
      await pump(tester, avatarKey: 'preset:05');

      await openSheet(tester);

      final picker = tester.widget<ProfileAvatarPicker>(
        find.byType(ProfileAvatarPicker),
      );
      expect(picker.selectedKey, 'preset:05');
    });

    testWidgets('picking one saves it and shows it large', (tester) async {
      await pump(tester);

      await choose(tester, 'preset:03');

      expect(repository.stored.avatarKey, 'preset:03');
      expect(shown(tester), 'preset:03');
    });

    testWidgets('picking none removes it', (tester) async {
      await pump(tester, avatarKey: 'preset:03');

      await choose(tester, null);

      expect(repository.stored.avatarKey, isNull);
      expect(shown(tester), isNull);
    });

    testWidgets('a failed save is reported', (tester) async {
      await pump(tester);
      repository.failure = const DatabaseFailure();

      await choose(tester, 'preset:02');

      expect(find.text("Couldn't save your choice"), findsOneWidget);
    });

    testWidgets('in Arabic it has its own texts', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      expect(find.text('بياناتك'), findsOneWidget);
      await openSheet(tester);
      expect(find.text('الصورة الشخصية'), findsOneWidget);
    });
  });

  group('digits', () {
    testWidgets('are not offered in English', (tester) async {
      await pump(tester);

      expect(find.byType(SegmentedButton<DigitStyle>), findsNothing);
    });

    testWidgets('appear when Arabic is picked', (tester) async {
      await pump(tester);

      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();

      expect(find.text('شكل الأرقام'), findsOneWidget);
      expect(selectionOf<DigitStyle>(tester), {DigitStyle.latin});
    });

    testWidgets('the choice is saved', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      await tester.tap(find.text('١٢٣'));
      await tester.pumpAndSettle();

      expect(repository.stored.digitStyle, DigitStyle.arabicIndic);
      expect(selectionOf<DigitStyle>(tester), {DigitStyle.arabicIndic});
    });
  });

  testWidgets('the week start is saved', (tester) async {
    await pump(tester);
    await tester.ensureVisible(find.text('Monday'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Monday'));
    await tester.pumpAndSettle();

    expect(repository.stored.weekStart, WeekStart.monday);
    expect(selectionOf<WeekStart>(tester), {WeekStart.monday});
  });

  testWidgets('the licenses row is at the end of the page', (tester) async {
    await pump(tester);

    await tester.ensureVisible(find.text('Open-source licenses'));
    await tester.pumpAndSettle();

    expect(find.text('About'), findsOneWidget);
    expect(find.text('Open-source licenses'), findsOneWidget);
  });

  group('fits a 360 wide phone with big text', () {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final mode in [AppThemeMode.light, AppThemeMode.dark]) {
        testWidgets('${locale.languageCode} ${mode.name}', (tester) async {
          await pump(tester, locale: locale, themeMode: mode, textScale: 1.5);

          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

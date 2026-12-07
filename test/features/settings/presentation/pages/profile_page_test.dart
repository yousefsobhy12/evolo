import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/extensions/text_direction_extension.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/presentation/pages/profile_page.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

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
    Future<void> choose(WidgetTester tester, String? key) async {
      final option = find.byKey(ProfileAvatarPicker.optionKey(key));
      await tester.ensureVisible(option);
      await tester.pump();
      await tester.tap(option);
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

    testWidgets('has a title and 13 options', (tester) async {
      await pump(tester);

      expect(find.text('Avatar'), findsOneWidget);
      expect(find.byType(ProfileAvatarPicker), findsOneWidget);
      expect(
        find.byWidgetPredicate(
          (w) => w.key.toString().contains('avatar-option-'),
        ),
        findsNWidgets(13),
      );
    });

    testWidgets('starts with no avatar', (tester) async {
      await pump(tester);

      expect(shown(tester), isNull);
    });

    testWidgets('shows the saved avatar', (tester) async {
      await pump(tester, avatarKey: 'preset:05');

      expect(shown(tester), 'preset:05');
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

    testWidgets('in Arabic it has its own title', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      expect(find.text('الصورة الشخصية'), findsOneWidget);
    });
  });

  // A focused field blinks its caret forever, so these tests step the clock
  // with `pump` and never use `pumpAndSettle` after typing.
  group('name', () {
    TextField field(WidgetTester tester) =>
        tester.widget<TextField>(find.byType(TextField));

    Future<void> type(WidgetTester tester, String text) async {
      await tester.enterText(find.byType(TextField), text);
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 100));
    }

    testWidgets('has a title and an empty field', (tester) async {
      await pump(tester);

      expect(find.text('Name'), findsOneWidget);
      expect(find.text('Optional'), findsOneWidget);
      expect(field(tester).controller!.text, isEmpty);
      expect(find.text('0/30'), findsOneWidget);
    });

    testWidgets('shows the saved name', (tester) async {
      await pump(tester, name: 'Joe');

      expect(field(tester).controller!.text, 'Joe');
      expect(find.text('3/30'), findsOneWidget);
    });

    testWidgets('typing saves it trimmed', (tester) async {
      await pump(tester);

      await type(tester, '  Joe ');

      expect(repository.stored.name, 'Joe');
      expect(cubit.state.preferences.name, 'Joe');
      expect(find.text('3/30'), findsOneWidget);
    });

    testWidgets('does not put the trimmed name back while typing', (
      tester,
    ) async {
      await pump(tester);

      await type(tester, 'Joe ');

      expect(field(tester).controller!.text, 'Joe ');
    });

    testWidgets('clearing the field removes the name', (tester) async {
      await pump(tester, name: 'Joe');

      await type(tester, '');

      expect(repository.stored.name, isNull);
      expect(cubit.state.preferences.name, isNull);
    });

    testWidgets('too long shows the error and saves nothing', (tester) async {
      await pump(tester);

      await type(tester, 'a' * 31);

      expect(find.text('Up to 30 characters'), findsOneWidget);
      expect(find.text('31/30'), findsOneWidget);
      expect(repository.saves, 0);
      expect(cubit.state.preferences.name, isNull);
    });

    testWidgets('going back under the limit saves again', (tester) async {
      await pump(tester);
      await type(tester, 'a' * 31);

      await type(tester, 'a' * 30);

      expect(find.text('Up to 30 characters'), findsNothing);
      expect(repository.stored.name, 'a' * 30);
    });

    testWidgets('reads in the direction of what is typed', (tester) async {
      await pump(tester);

      await type(tester, 'يوسف');

      expect(field(tester).textDirection, TextDirection.rtl);
      expect(
        field(tester).controller!.text.detectedTextDirection,
        TextDirection.rtl,
      );
    });

    testWidgets('a failed save is reported', (tester) async {
      await pump(tester);
      repository.failure = const DatabaseFailure();

      await type(tester, 'Joe');

      expect(find.text("Couldn't save your choice"), findsOneWidget);
    });

    testWidgets('in Arabic it has its own title and hint', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      expect(find.text('الاسم'), findsOneWidget);
      expect(find.text('اختياري'), findsOneWidget);
    });
  });

  group('data', () {
    Future<void> showExport(WidgetTester tester) async {
      final button = find.text('Export data');
      await tester.ensureVisible(button);
      await tester.pumpAndSettle();
    }

    testWidgets('has a title and the export button', (tester) async {
      await pump(tester);
      await showExport(tester);

      expect(find.text('Your data'), findsOneWidget);
      expect(find.text('Export data'), findsOneWidget);
    });

    testWidgets('the button exports', (tester) async {
      await pump(tester);
      await showExport(tester);

      await tester.tap(find.text('Export data'));

      verify(exportCubit.export).called(1);
    });

    testWidgets('in Arabic it has its own title', (tester) async {
      await pump(tester, locale: const Locale('ar'));
      await tester.ensureVisible(find.text('تصدير البيانات'));
      await tester.pumpAndSettle();

      expect(find.text('بياناتك'), findsOneWidget);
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

import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/l10n/locale_cubit.dart';
import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/core/theme/theme_mode_cubit.dart';
import 'package:evolo/core/widgets/profile_avatar_placeholder.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:evolo/features/settings/presentation/pages/profile_page.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late LocaleCubit localeCubit;
  late ThemeModeCubit themeCubit;

  /// The real cubits driving a real app, like `EvoloApp`, so a tap is seen
  /// all the way to the screen. `pumpApp` cannot do this: its language and
  /// theme are fixed.
  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    ThemeMode themeMode = ThemeMode.light,
    double textScale = 1,
  }) async {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    localeCubit = LocaleCubit(initial: locale);
    themeCubit = ThemeModeCubit(initial: themeMode);
    addTearDown(localeCubit.close);
    addTearDown(themeCubit.close);

    await tester.pumpWidget(
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: localeCubit),
          BlocProvider.value(value: themeCubit),
        ],
        child: Builder(
          builder: (context) {
            final current = context.watch<LocaleCubit>().state;
            return MaterialApp(
              locale: current,
              supportedLocales: AppLocalizations.supportedLocales,
              localizationsDelegates: const [
                AppLocalizations.delegate,
                ...GlobalMaterialLocalizations.delegates,
              ],
              theme: AppTheme.light(current),
              darkTheme: AppTheme.dark(current),
              themeMode: context.watch<ThemeModeCubit>().state,
              builder: (context, child) => MediaQuery(
                data: MediaQuery.of(context)
                    .copyWith(textScaler: TextScaler.linear(textScale)),
                child: child!,
              ),
              home: const ProfilePage(),
            );
          },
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
        'Light',
        'Dark',
      ]) {
        expect(find.text(text), findsOneWidget, reason: text);
      }
      expect(
        tester.getSize(find.byType(ProfileAvatarPlaceholder)),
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

    testWidgets('the selected segments follow the cubits', (tester) async {
      await pump(tester, locale: const Locale('ar'), themeMode: ThemeMode.dark);

      expect(selectionOf<Locale>(tester), {const Locale('ar')});
      expect(selectionOf<ThemeMode>(tester), {ThemeMode.dark});
    });
  });

  group('changing', () {
    testWidgets('picking Arabic turns the page to RTL', (tester) async {
      await pump(tester);

      await tester.tap(find.text('العربية'));
      await tester.pumpAndSettle();

      expect(localeCubit.state, const Locale('ar'));
      expect(find.text('اللغة'), findsOneWidget);
      expect(Directionality.of(pageContext(tester)), TextDirection.rtl);
    });

    testWidgets('picking English turns it back to LTR', (tester) async {
      await pump(tester, locale: const Locale('ar'));

      await tester.tap(find.text('English'));
      await tester.pumpAndSettle();

      expect(localeCubit.state, const Locale('en'));
      expect(find.text('Language'), findsOneWidget);
      expect(Directionality.of(pageContext(tester)), TextDirection.ltr);
    });

    testWidgets('the theme goes to dark and back', (tester) async {
      await pump(tester);

      await tester.tap(find.text('Dark'));
      await tester.pumpAndSettle();

      expect(themeCubit.state, ThemeMode.dark);
      expect(Theme.of(pageContext(tester)).brightness, Brightness.dark);

      await tester.tap(find.text('Light'));
      await tester.pumpAndSettle();

      expect(themeCubit.state, ThemeMode.light);
      expect(Theme.of(pageContext(tester)).brightness, Brightness.light);
    });
  });

  group('fits a 360 wide phone with big text', () {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final mode in [ThemeMode.light, ThemeMode.dark]) {
        testWidgets('${locale.languageCode} ${mode.name}', (tester) async {
          await pump(tester, locale: locale, themeMode: mode, textScale: 1.5);

          expect(tester.takeException(), isNull);
        });
      }
    }
  });
}

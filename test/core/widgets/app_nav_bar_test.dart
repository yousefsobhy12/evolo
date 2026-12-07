import 'package:evolo/core/theme/app_colors.dart';
import 'package:evolo/core/utils/breakpoints.dart';
import 'package:evolo/core/widgets/app_nav_bar.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:evolo/core/widgets/profile_avatar.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/contrast_ratio.dart';
import '../../helpers/pump_app.dart';

void main() {
  Widget host({
    AppNavTab currentTab = AppNavTab.home,
    ValueChanged<AppNavTab>? onTabSelected,
    VoidCallback? onAddPressed,
    String? avatarKey,
  }) {
    return Scaffold(
      body: const SizedBox.expand(),
      bottomNavigationBar: AppNavBar(
        currentTab: currentTab,
        onTabSelected: onTabSelected ?? (_) {},
        onAddPressed: onAddPressed ?? () {},
        avatarKey: avatarKey,
      ),
    );
  }

  Finder item(AppNavTab tab) => find.byKey(ValueKey(tab));

  /// The semantics the bar itself declares for [tab].
  Semantics semanticsOf(WidgetTester tester, AppNavTab tab) {
    final finder = find
        .descendant(of: item(tab), matching: find.byType(Semantics))
        .first;
    return tester.widget<Semantics>(finder);
  }

  group('glass', () {
    for (final (brightness, colors) in [
      (Brightness.light, AppColors.light),
      (Brightness.dark, AppColors.dark),
    ]) {
      testWidgets(
        'the capsule and the add ring are glass tinted navBar (${brightness.name})',
        (tester) async {
          await pumpApp(tester, home: host(), brightness: brightness);

          final surfaces = find.byType(GlassSurface);
          expect(surfaces, findsNWidgets(2));
          for (var i = 0; i < 2; i++) {
            final surface = surfaces.at(i);
            expect(
              find.descendant(
                of: surface,
                matching: find.byType(BackdropFilter),
              ),
              findsOneWidget,
            );
            // The one box inside the glass washed with the bar tint.
            final tinted = find.descendant(
              of: surface,
              matching: find.byWidgetPredicate(
                (widget) =>
                    widget is DecoratedBox &&
                    (widget.decoration as BoxDecoration?)?.color ==
                        colors.navBar.withValues(alpha: 0.8),
              ),
            );
            expect(tinted, findsOneWidget);
          }
        },
      );
    }

    testWidgets('the capsule keeps the navBar radius, not the glass one', (
      tester,
    ) async {
      await pumpApp(tester, home: host());

      final capsule = tester.widget<GlassSurface>(
        find
            .ancestor(
              of: find.byKey(AppNavBar.highlightKey),
              matching: find.byType(GlassSurface),
            )
            .first,
      );
      expect(capsule.borderRadius, const BorderRadius.all(Radius.circular(28)));
    });
  });

  group('profile avatar', () {
    testWidgets('without a key the profile tab is the person icon', (
      tester,
    ) async {
      await pumpApp(tester, home: host());

      expect(find.byIcon(Icons.person_outline), findsOneWidget);
      expect(find.byType(ProfileAvatar), findsNothing);
    });

    testWidgets('with a key the profile tab shows the avatar', (tester) async {
      await pumpApp(tester, home: host(avatarKey: 'preset:03'));

      expect(find.byType(ProfileAvatar), findsOneWidget);
      expect(find.byIcon(Icons.person_outline), findsNothing);
      expect(find.byIcon(Icons.person), findsNothing);
    });

    testWidgets('an unknown key falls back to the person icon', (tester) async {
      await pumpApp(tester, home: host(avatarKey: 'file:/x.png'));

      expect(find.byIcon(Icons.person_outline), findsOneWidget);
    });

    testWidgets('the tab is still tappable with an avatar', (tester) async {
      final tapped = <AppNavTab>[];
      await pumpApp(
        tester,
        home: host(avatarKey: 'preset:03', onTabSelected: tapped.add),
      );

      await tester.tap(item(AppNavTab.profile));

      expect(tapped, [AppNavTab.profile]);
    });
  });

  group('taps', () {
    testWidgets('each tab reports itself, the open one too', (tester) async {
      final tapped = <AppNavTab>[];
      await pumpApp(tester, home: host(onTabSelected: tapped.add));

      for (final tab in AppNavTab.values) {
        await tester.tap(item(tab));
      }

      expect(tapped, AppNavTab.values);
    });

    testWidgets('the add button does not count as a tab', (tester) async {
      var adds = 0;
      final tapped = <AppNavTab>[];
      await pumpApp(
        tester,
        home: host(onTabSelected: tapped.add, onAddPressed: () => adds++),
      );

      await tester.tap(find.byTooltip('Add habit'));

      expect(adds, 1);
      expect(tapped, isEmpty);
    });
  });

  group('names for screen readers', () {
    const names = {
      'en': ['Home', 'All habits', 'Statistics', 'Profile'],
      'ar': ['الرئيسية', 'كل العادات', 'الإحصائيات', 'البروفايل'],
    };

    for (final MapEntry(key: code, value: labels) in names.entries) {
      testWidgets('every tab has a name and no visible text ($code)', (
        tester,
      ) async {
        await pumpApp(tester, home: host(), locale: Locale(code));

        for (final (index, tab) in AppNavTab.values.indexed) {
          expect(semanticsOf(tester, tab).properties.label, labels[index]);
          expect(semanticsOf(tester, tab).properties.button, isTrue);
          expect(
            find.byWidgetPredicate(
              (widget) => widget is Tooltip && widget.message == labels[index],
            ),
            findsOneWidget,
          );
          expect(find.text(labels[index]), findsNothing);
        }
      });
    }

    testWidgets('only the open tab is selected', (tester) async {
      await pumpApp(tester, home: host(currentTab: AppNavTab.stats));

      for (final tab in AppNavTab.values) {
        expect(
          semanticsOf(tester, tab).properties.selected,
          tab == AppNavTab.stats,
        );
      }
    });
  });

  group('the selected tab does not depend on color alone', () {
    testWidgets('the open icon is filled, the others are outlined', (
      tester,
    ) async {
      await pumpApp(tester, home: host());

      expect(find.byIcon(Icons.home), findsOneWidget);
      expect(find.byIcon(Icons.assignment_outlined), findsOneWidget);
      expect(find.byIcon(Icons.insert_chart_outlined), findsOneWidget);
      expect(find.byIcon(Icons.person_outline), findsOneWidget);

      await pumpApp(tester, home: host(currentTab: AppNavTab.habits));
      await tester.pumpAndSettle();

      expect(find.byIcon(Icons.home), findsNothing);
      expect(find.byIcon(Icons.home_outlined), findsOneWidget);
      expect(find.byIcon(Icons.assignment), findsOneWidget);
      expect(find.byIcon(Icons.insert_chart_outlined), findsOneWidget);
    });

    test('everything on the bar is visible in both themes', () {
      for (final colors in [AppColors.light, AppColors.dark]) {
        for (final (front, back) in [
          // The closed icons, the circle and the add button.
          (colors.onNavBar, colors.navBar),
          (colors.navHighlight, colors.navBar),
          (colors.primary, colors.navBar),
          // The icons on the two fills.
          (colors.onNavHighlight, colors.navHighlight),
          (colors.onPrimary, colors.primary),
        ]) {
          expect(contrastRatio(front, back), greaterThanOrEqualTo(3));
        }
      }
    });
  });

  group('the add button is the only solid orange', () {
    for (final (brightness, colors) in [
      (Brightness.light, AppColors.light),
      (Brightness.dark, AppColors.dark),
    ]) {
      testWidgets('the open tab is marked softer (${brightness.name})', (
        tester,
      ) async {
        await pumpApp(tester, home: host(), brightness: brightness);

        final circle = tester.widget<Container>(
          find.byKey(AppNavBar.highlightKey),
        );
        final button = tester.widget<FloatingActionButton>(
          find.byType(FloatingActionButton),
        );

        expect(
          (circle.decoration! as BoxDecoration).color,
          colors.navHighlight,
        );
        expect(button.backgroundColor, colors.primary);
        expect(colors.navHighlight, isNot(colors.primary));
      });
    }
  });

  group('the sliding circle', () {
    late ValueNotifier<AppNavTab> openTab;

    setUp(() => openTab = ValueNotifier(AppNavTab.home));
    tearDown(() => openTab.dispose());

    Future<void> pumpBar(
      WidgetTester tester, {
      Locale locale = const Locale('en'),
      bool reduceMotion = false,
    }) {
      return pumpApp(
        tester,
        locale: locale,
        home: Builder(
          builder: (context) => MediaQuery(
            data: MediaQuery.of(context)
                .copyWith(disableAnimations: reduceMotion),
            child: ValueListenableBuilder<AppNavTab>(
              valueListenable: openTab,
              builder: (_, tab, _) => host(currentTab: tab),
            ),
          ),
        ),
      );
    }

    double circleX(WidgetTester tester) =>
        tester.getCenter(find.byKey(AppNavBar.highlightKey)).dx;

    double tabX(WidgetTester tester, AppNavTab tab) =>
        tester.getCenter(item(tab)).dx;

    for (final code in ['en', 'ar']) {
      testWidgets('sits under the open tab ($code)', (tester) async {
        await pumpBar(tester, locale: Locale(code));

        for (final tab in AppNavTab.values) {
          openTab.value = tab;
          await tester.pumpAndSettle();

          expect(circleX(tester), moreOrLessEquals(tabX(tester, tab)));
        }
      });
    }

    testWidgets('slides to the new tab', (tester) async {
      await pumpBar(tester);

      openTab.value = AppNavTab.profile;
      await tester.pump();
      await tester.pump(AppNavBar.slideDuration ~/ 4);

      expect(circleX(tester), greaterThan(tabX(tester, AppNavTab.home)));
      expect(circleX(tester), lessThan(tabX(tester, AppNavTab.profile)));

      await tester.pumpAndSettle();
    });

    testWidgets('jumps when animations are turned off', (tester) async {
      await pumpBar(tester, reduceMotion: true);

      openTab.value = AppNavTab.profile;
      await tester.pump();

      expect(
        circleX(tester),
        moreOrLessEquals(tabX(tester, AppNavTab.profile)),
      );
    });
  });

  group('layout', () {
    testWidgets('takes only its own height, not the screen', (tester) async {
      await pumpApp(tester, home: host());

      // 22 of the add button + 68 of the capsule + 12 under.
      expect(tester.getSize(find.byType(AppNavBar)).height, 102);
    });

    for (final width in [320.0, 360.0]) {
      testWidgets('touch targets are at least 48 on a $width phone', (
        tester,
      ) async {
        await pumpApp(tester, home: host(), size: Size(width, 800));

        for (final tab in AppNavTab.values) {
          final size = tester.getSize(item(tab));
          expect(size.width, greaterThanOrEqualTo(48));
          expect(size.height, greaterThanOrEqualTo(48));
        }
        expect(
          tester.getSize(find.byType(FloatingActionButton)),
          const Size.square(56),
        );
      });
    }

    testWidgets('the raised part of the add button takes taps', (tester) async {
      var adds = 0;
      await pumpApp(tester, home: host(onAddPressed: () => adds++));
      final button = tester.getRect(find.byType(FloatingActionButton));

      await tester.tapAt(Offset(button.center.dx, button.top + 3));

      expect(adds, 1);
    });

    testWidgets('beside the add button, taps reach the page', (tester) async {
      var pageTaps = 0;
      final tapped = <AppNavTab>[];
      await pumpApp(
        tester,
        home: Scaffold(
          extendBody: true,
          body: GestureDetector(
            behavior: HitTestBehavior.opaque,
            onTap: () => pageTaps++,
            child: const SizedBox.expand(),
          ),
          bottomNavigationBar: AppNavBar(
            currentTab: AppNavTab.home,
            onTabSelected: tapped.add,
            onAddPressed: () {},
          ),
        ),
      );
      final bar = tester.getRect(find.byType(AppNavBar));

      // Inside the bar's box, above the capsule.
      await tester.tapAt(
        Offset(tester.getCenter(item(AppNavTab.home)).dx, bar.top + 8),
      );

      expect(pageTaps, 1);
      expect(tapped, isEmpty);
    });

    double centerX(WidgetTester tester, Finder finder) =>
        tester.getCenter(finder).dx;

    /// Every button of the bar, from left to right.
    List<double> positions(WidgetTester tester) => [
      centerX(tester, item(AppNavTab.home)),
      centerX(tester, item(AppNavTab.habits)),
      centerX(tester, find.byType(FloatingActionButton)),
      centerX(tester, item(AppNavTab.stats)),
      centerX(tester, item(AppNavTab.profile)),
    ];

    testWidgets('in English home is on the left, add in the middle', (
      tester,
    ) async {
      await pumpApp(tester, home: host());

      final xs = positions(tester);
      expect(xs, [...xs]..sort());
      expect(xs[2], 180);
    });

    testWidgets('in Arabic the order is mirrored', (tester) async {
      await pumpApp(tester, home: host(), locale: const Locale('ar'));

      final xs = positions(tester).reversed.toList();
      expect(xs, [...xs]..sort());
      expect(xs[2], 180);
    });

    testWidgets('on a wide screen it is as wide as the content', (
      tester,
    ) async {
      await pumpApp(tester, home: host(), size: const Size(1000, 800));

      final start = tester.getRect(item(AppNavTab.home)).left;
      final end = tester.getRect(item(AppNavTab.profile)).right;

      expect(end - start, lessThanOrEqualTo(Breakpoints.maxContentWidth));
      expect((start + end) / 2, moreOrLessEquals(500));
    });

    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final brightness in Brightness.values) {
        testWidgets(
          'fits 360 with big text ${locale.languageCode} ${brightness.name}',
          (tester) async {
            await pumpApp(
              tester,
              home: host(currentTab: AppNavTab.profile),
              locale: locale,
              brightness: brightness,
              textScale: 1.5,
            );

            expect(tester.takeException(), isNull);
          },
        );
      }
    }
  });
}

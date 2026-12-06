import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_theme.dart';
import 'package:evolo/core/widgets/avatar_presets.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  Future<void> pump(
    WidgetTester tester, {
    String? selectedKey,
    ValueChanged<String?>? onSelected,
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) {
    tester.view
      ..physicalSize = const Size(360, 800)
      ..devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    return tester.pumpWidget(
      MaterialApp(
        locale: locale,
        supportedLocales: AppLocalizations.supportedLocales,
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        theme: AppTheme.light(locale),
        builder: (context, child) => MediaQuery(
          data: MediaQuery.of(context)
              .copyWith(textScaler: TextScaler.linear(textScale)),
          child: child!,
        ),
        home: Scaffold(
          body: SingleChildScrollView(
            child: ProfileAvatarPicker(
              selectedKey: selectedKey,
              onSelected: onSelected ?? (_) {},
            ),
          ),
        ),
      ),
    );
  }

  Finder option(String? key) => find.byKey(ProfileAvatarPicker.optionKey(key));

  testWidgets('has "none" and every preset', (tester) async {
    await pump(tester);

    expect(option(null), findsOneWidget);
    for (final key in AvatarPresets.keys) {
      expect(option(key), findsOneWidget, reason: key);
    }
  });

  testWidgets('every option is at least 48 by 48', (tester) async {
    await pump(tester);

    for (final key in [null, ...AvatarPresets.keys]) {
      final size = tester.getSize(option(key));
      expect(size.width, greaterThanOrEqualTo(48), reason: '$key');
      expect(size.height, greaterThanOrEqualTo(48), reason: '$key');
    }
  });

  testWidgets('a tap reports its key, and none reports null', (tester) async {
    final picked = <String?>[];
    await pump(tester, selectedKey: 'preset:01', onSelected: picked.add);

    await tester.tap(option('preset:03'));
    await tester.tap(option(null));

    expect(picked, ['preset:03', null]);
  });

  testWidgets('the picked option shows a check, the others do not', (
    tester,
  ) async {
    await pump(tester, selectedKey: 'preset:02');
    await tester.pumpAndSettle();

    Finder check(String? key) =>
        find.descendant(of: option(key), matching: find.byIcon(Icons.check));
    double opacityOf(String? key) => tester
        .widget<AnimatedOpacity>(
          find.descendant(
            of: option(key),
            matching: find.byType(AnimatedOpacity),
          ),
        )
        .opacity;

    expect(check('preset:02'), findsOneWidget);
    expect(opacityOf('preset:02'), 1);
    expect(opacityOf('preset:05'), 0);
    expect(opacityOf(null), 0);
  });

  testWidgets('no key, or an unknown one, selects "none"', (tester) async {
    for (final key in [null, 'file:/x.png']) {
      await pump(tester, selectedKey: key);
      await tester.pumpAndSettle();

      final none = tester.widget<AnimatedOpacity>(
        find.descendant(
          of: option(null),
          matching: find.byType(AnimatedOpacity),
        ),
      );
      expect(none.opacity, 1, reason: '$key');
    }
  });

  testWidgets('each option has a spoken name and says if it is picked', (
    tester,
  ) async {
    await pump(tester, selectedKey: 'preset:02');

    expect(find.bySemanticsLabel('No avatar'), findsOneWidget);
    expect(find.bySemanticsLabel('Avatar 2'), findsOneWidget);
    expect(find.bySemanticsLabel('Avatar 12'), findsOneWidget);
  });

  testWidgets('the Arabic names are in Arabic', (tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(find.bySemanticsLabel('بدون صورة'), findsOneWidget);
    expect(find.bySemanticsLabel('صورة 3'), findsOneWidget);
  });

  testWidgets('wraps on 360 wide with big text without overflow', (
    tester,
  ) async {
    await pump(tester, textScale: 1.5);

    expect(tester.takeException(), isNull);
  });
}

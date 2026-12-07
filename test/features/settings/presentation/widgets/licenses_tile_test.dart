import 'package:evolo/features/settings/presentation/widgets/licenses_tile.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  // The licenses page lists whatever the registry holds. A small known list
  // keeps the test from depending on the packages of this project.
  setUp(() {
    LicenseRegistry.reset();
    LicenseRegistry.addLicense(
      () => Stream.value(
        const LicenseEntryWithLineBreaks(['a package'], 'its license'),
      ),
    );
  });
  tearDown(LicenseRegistry.reset);

  Future<void> pump(
    WidgetTester tester, {
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) => pumpApp(
    tester,
    locale: locale,
    textScale: textScale,
    home: const Scaffold(body: LicensesTile()),
  );

  testWidgets('says what the page lists', (tester) async {
    await pump(tester);

    expect(find.text('Open-source licenses'), findsOneWidget);
    expect(
      find.text('Fonts, avatars and packages used in the app'),
      findsOneWidget,
    );
  });

  testWidgets('in Arabic it has its own texts', (tester) async {
    await pump(tester, locale: const Locale('ar'));

    expect(find.text('تراخيص المصادر المفتوحة'), findsOneWidget);
    expect(find.text('Open-source licenses'), findsNothing);
  });

  testWidgets('a tap opens the licenses page', (tester) async {
    await pump(tester);

    await tester.tap(find.byType(ListTile));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));

    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('has no overflow with big text on a 360 wide phone', (
    tester,
  ) async {
    await pump(tester, textScale: 1.5);

    expect(tester.takeException(), isNull);
  });
}

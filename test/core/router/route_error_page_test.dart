import 'package:evolo/core/router/route_error_page.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

/// The route error page on its own: the shared [StateMessage], the same
/// strings, in both languages and both themes. Navigation (Go home) is
/// covered by the full-app test in test/app_test.dart, because the page
/// needs a router to navigate.
void main() {
  setUpAll(initializeTestLocales);

  testWidgets('renders the shared state message in Arabic', (tester) async {
    await pumpApp(
      tester,
      home: const RouteErrorPage(),
      locale: const Locale('ar'),
    );

    expect(find.byType(StateMessage), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('الصفحة غير موجودة'), findsOneWidget);
    expect(find.text('هذه الصفحة غير موجودة أو تم نقلها.'), findsOneWidget);
    expect(find.text('العودة للرئيسية'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('renders in English, dark', (tester) async {
    await pumpApp(
      tester,
      home: const RouteErrorPage(),
      brightness: Brightness.dark,
    );

    expect(find.byType(StateMessage), findsOneWidget);
    expect(find.byIcon(Icons.error_outline), findsOneWidget);
    expect(find.text('Page not found'), findsOneWidget);
    expect(find.text("This page doesn't exist or was moved."), findsOneWidget);
    expect(find.text('Go home'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not overflow at text scale 1.5 in Arabic, dark', (
    tester,
  ) async {
    await pumpApp(
      tester,
      home: const RouteErrorPage(),
      locale: const Locale('ar'),
      brightness: Brightness.dark,
      textScale: 1.5,
    );
    await tester.pumpAndSettle();

    expect(find.byType(StateMessage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('does not overflow at text scale 1.5 in English, light', (
    tester,
  ) async {
    await pumpApp(tester, home: const RouteErrorPage(), textScale: 1.5);
    await tester.pumpAndSettle();

    expect(find.byType(StateMessage), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

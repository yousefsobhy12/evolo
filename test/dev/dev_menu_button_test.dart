import 'package:evolo/dev/debug_flags.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  tearDown(() {
    // A static flag leaks between tests: always leave it off.
    DebugFlags.simulateSlowLoading = false;
  });

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
  }

  testWidgets('the slow loading toggle flips the flag and shows a check', (
    tester,
  ) async {
    await pumpApp(tester, home: const Scaffold(body: DevMenuButton()));
    expect(DebugFlags.simulateSlowLoading, isFalse);

    await openMenu(tester);
    expect(find.byIcon(Icons.done), findsNothing);
    await tester.tap(find.text('Simulate slow loading'));
    await tester.pumpAndSettle();
    expect(DebugFlags.simulateSlowLoading, isTrue);

    await openMenu(tester);
    expect(find.byIcon(Icons.done), findsOneWidget);
    await tester.tap(find.text('Simulate slow loading'));
    await tester.pumpAndSettle();
    expect(DebugFlags.simulateSlowLoading, isFalse);
  });
}

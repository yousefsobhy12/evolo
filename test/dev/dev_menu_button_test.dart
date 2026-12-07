import 'package:drift/drift.dart' show DatabaseConnection;
import 'package:drift/native.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/dev/debug_flags.dart';
import 'package:evolo/dev/dev_menu_button.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:get_it/get_it.dart';
import 'package:material_ui/material_ui.dart';

import '../helpers/pump_app.dart';

void main() {
  late AppDatabase database;

  setUp(() async {
    database = AppDatabase(
      DatabaseConnection(
        NativeDatabase.memory(),
        closeStreamsSynchronously: true,
      ),
    );
    addTearDown(database.close);
    // The toggle persists through the service locator.
    await GetIt.instance.reset();
    GetIt.instance.registerSingleton<AppDatabase>(database);
  });

  tearDown(() async {
    // A static flag leaks between tests: always leave it off.
    DebugFlags.simulateSlowLoading = false;
    await GetIt.instance.reset();
  });

  Future<int> storedRowCount() async =>
      (await database.select(database.appSettings).get()).length;

  Future<void> openMenu(WidgetTester tester) async {
    await tester.tap(find.byIcon(Icons.more_vert));
    await tester.pumpAndSettle();
  }

  /// The item itself, not its label: tapping the label's center warns that
  /// the offset does not hit-test on the text (the item's InkWell takes
  /// the tap), even though the tap works.
  Finder slowLoadingItem() => find.widgetWithText(
    CheckedPopupMenuItem<VoidCallback>,
    'Simulate slow loading',
  );

  testWidgets('the slow loading toggle flips the flag and shows a check', (
    tester,
  ) async {
    await pumpApp(tester, home: const Scaffold(body: DevMenuButton()));
    expect(DebugFlags.simulateSlowLoading, isFalse);

    await openMenu(tester);
    expect(find.byIcon(Icons.done), findsNothing);
    await tester.tap(slowLoadingItem());
    await tester.pumpAndSettle();
    expect(DebugFlags.simulateSlowLoading, isTrue);
    // Persisted, so it survives a restart.
    expect(await storedRowCount(), 1);

    await openMenu(tester);
    expect(find.byIcon(Icons.done), findsOneWidget);
    await tester.tap(slowLoadingItem());
    await tester.pumpAndSettle();
    expect(DebugFlags.simulateSlowLoading, isFalse);
    // Turning it off removes the row: absent always means off.
    expect(await storedRowCount(), 0);
  });
}

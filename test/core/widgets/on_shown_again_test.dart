import 'package:evolo/core/widgets/on_shown_again.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  late int calls;

  setUp(() => calls = 0);

  Future<void> pump(WidgetTester tester, {required bool shown}) async {
    await tester.pumpWidget(
      TickerMode(
        enabled: shown,
        child: OnShownAgain(
          onShownAgain: () => calls++,
          child: const SizedBox(),
        ),
      ),
    );
    // The callback runs after a frame.
    await tester.pump();
  }

  testWidgets('says nothing the first time', (tester) async {
    await pump(tester, shown: true);

    expect(calls, 0);
  });

  testWidgets('says nothing when hidden, once when back', (tester) async {
    await pump(tester, shown: true);

    await pump(tester, shown: false);
    expect(calls, 0);

    await pump(tester, shown: true);
    expect(calls, 1);

    // A rebuild with no change is not a return.
    await pump(tester, shown: true);
    expect(calls, 1);
  });

  testWidgets('says it every time it comes back', (tester) async {
    await pump(tester, shown: true);

    for (var i = 0; i < 2; i++) {
      await pump(tester, shown: false);
      await pump(tester, shown: true);
    }

    expect(calls, 2);
  });
}

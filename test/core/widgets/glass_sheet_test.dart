import 'dart:async';

import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/widgets/glass_sheet.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  /// A sheet like the real ones: a scrolling list with a fixed button under
  /// it, outside the scroll.
  Future<void> openSheet(WidgetTester tester, {double textScale = 1}) async {
    await pumpApp(
      tester,
      textScale: textScale,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () => unawaited(
                showGlassSheet<void>(
                  context,
                  builder: (_) => Column(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Flexible(
                        child: SingleChildScrollView(
                          child: Column(
                            children: [
                              for (var i = 0; i < 40; i++) Text('Row $i'),
                            ],
                          ),
                        ),
                      ),
                      FilledButton(
                        onPressed: () => Navigator.of(context).pop(),
                        child: const Text('Done'),
                      ),
                    ],
                  ),
                ),
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
  }

  testWidgets('is glass with a top-only radius', (tester) async {
    await openSheet(tester);

    final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
    expect(
      surface.borderRadius,
      const BorderRadius.vertical(top: Radius.circular(AppRadius.glass)),
    );
    expect(find.byType(BackdropFilter), findsOneWidget);
    // Modal glass is half tint over a light barrier, so the page behind
    // shows through instead of reading as solid grey.
    expect(surface.tintAlpha, modalGlassTintAlpha);
    expect(
      tester
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .any((barrier) => barrier.color == modalGlassBarrierColor),
      isTrue,
    );
  });

  testWidgets('the drag handle sits on the glass', (tester) async {
    await openSheet(tester);

    final handle = find.byWidgetPredicate(
      (widget) =>
          widget is SizedBox && widget.width == 32 && widget.height == 4,
    );
    expect(handle, findsOneWidget);
    final box = tester.widget<DecoratedBox>(
      find.ancestor(of: handle, matching: find.byType(DecoratedBox)).first,
    );
    expect(
      (box.decoration as BoxDecoration).color,
      // The theme's onSurfaceVariant, dimmed like the stock handle.
      Theme.of(tester.element(find.byType(Scaffold)))
          .colorScheme
          .onSurfaceVariant
          .withValues(alpha: 0.4),
    );
  });

  testWidgets('Done closes the sheet', (tester) async {
    await openSheet(tester);

    await tester.tap(find.text('Done'));
    await tester.pumpAndSettle();

    expect(find.text('Row 0'), findsNothing);
  });

  testWidgets('long content scrolls and Done stays visible at 1.5', (
    tester,
  ) async {
    await openSheet(tester, textScale: 1.5);

    expect(tester.takeException(), isNull);
    final done = tester.getRect(find.text('Done'));
    expect(done.bottom, lessThanOrEqualTo(800));

    // The list scrolls: flinging it moves the first rows above the sheet.
    final before = tester.getRect(find.text('Row 0')).top;
    await tester.fling(
      find.byType(SingleChildScrollView),
      const Offset(0, -400),
      1000,
    );
    await tester.pumpAndSettle();
    expect(tester.getRect(find.text('Row 0')).top, lessThan(before - 100));
    expect(find.text('Done'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });
}

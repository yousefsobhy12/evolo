import 'package:evolo/core/widgets/glass_dialog.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  /// Opens a glass dialog and returns what its buttons popped.
  Future<bool?> openDialog(
    WidgetTester tester, {
    double textScale = 1,
    String content =
        'This cannot be undone. The habit and its history will be gone.',
  }) async {
    bool? result;
    await pumpApp(
      tester,
      textScale: textScale,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () async {
                result = await showGlassDialog<bool>(
                  context,
                  builder: (dialogContext) => GlassDialog(
                    title: const Text('Delete habit?'),
                    content: Text(content),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    return result;
  }

  testWidgets('is glass and keeps the title, content and actions', (
    tester,
  ) async {
    await openDialog(tester);

    expect(find.byType(GlassSurface), findsOneWidget);
    expect(find.byType(BackdropFilter), findsOneWidget);
    // Modal glass is half tint over a light barrier, so the page behind
    // shows through instead of reading as solid grey.
    expect(
      tester.widget<GlassSurface>(find.byType(GlassSurface)).tintAlpha,
      modalGlassTintAlpha,
    );
    expect(
      tester
          .widgetList<ModalBarrier>(find.byType(ModalBarrier))
          .any((barrier) => barrier.color == modalGlassBarrierColor),
      isTrue,
    );
    expect(find.text('Delete habit?'), findsOneWidget);
    expect(
      find.text(
        'This cannot be undone. The habit and its history will be gone.',
      ),
      findsOneWidget,
    );
    expect(find.text('Cancel'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
  });

  testWidgets('Cancel pops false, Delete pops true', (tester) async {
    bool? result;
    await pumpApp(
      tester,
      home: Scaffold(
        body: Builder(
          builder: (context) => Center(
            child: FilledButton(
              onPressed: () async {
                result = await showDialog<bool>(
                  context: context,
                  builder: (dialogContext) => GlassDialog(
                    title: const Text('Delete habit?'),
                    content: const Text('Are you sure?'),
                    actions: [
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(false),
                        child: const Text('Cancel'),
                      ),
                      TextButton(
                        onPressed: () => Navigator.of(dialogContext).pop(true),
                        child: const Text('Delete'),
                      ),
                    ],
                  ),
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ),
    );

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Delete'));
    await tester.pumpAndSettle();
    expect(result, isTrue);

    await tester.tap(find.text('Open'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Cancel'));
    await tester.pumpAndSettle();
    expect(result, isFalse);
  });

  testWidgets('fits a 360 phone with big text', (tester) async {
    await openDialog(
      tester,
      textScale: 1.5,
      content:
          'This cannot be undone. The habit and its history will be gone, '
          'including every day you already completed and the streak you '
          'built over weeks of showing up.',
    );

    expect(find.text('Delete habit?'), findsOneWidget);
    expect(find.text('Delete'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets(
    'the actions overflow like the stock dialog instead of clipping',
    (tester) async {
      await openDialog(tester, content: 'Short.');

      // With the wide test font the two buttons do not fit side by side, so
      // the OverflowBar stacks them — exactly like the stock AlertDialog
      // does in the same setup. Both stay fully visible and right-aligned.
      final cancel = tester.getRect(find.widgetWithText(TextButton, 'Cancel'));
      final delete = tester.getRect(find.widgetWithText(TextButton, 'Delete'));
      expect(delete.top, moreOrLessEquals(cancel.bottom));
      expect(cancel.right, moreOrLessEquals(delete.right));
      expect(tester.takeException(), isNull);
    },
  );
}

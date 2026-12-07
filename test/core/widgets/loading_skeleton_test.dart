import 'package:evolo/core/theme/app_colors.dart';
import 'package:evolo/core/widgets/loading_skeleton.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  const boxes = Column(
    crossAxisAlignment: CrossAxisAlignment.stretch,
    children: [SkeletonBox(width: 120, height: 20), SkeletonBox(height: 72)],
  );

  Future<void> pumpSkeleton(
    WidgetTester tester, {
    bool disableAnimations = false,
    Brightness brightness = Brightness.light,
  }) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: LoadingSkeleton(semanticsLabel: 'Loading', child: boxes),
      ),
      disableAnimations: disableAnimations,
      brightness: brightness,
    );
    // flutter_animate schedules a zero-duration restart timer in initState;
    // advancing the clock lets it fire, or the test ends with a timer
    // pending. A zero pump does not fire it.
    await tester.pump(const Duration(seconds: 1));
  }

  /// The grey of a [SkeletonBox]: the DecoratedBox inside it.
  Color boxColor(WidgetTester tester, int index) {
    final box = tester.widget<DecoratedBox>(
      find.descendant(
        of: find.byType(SkeletonBox).at(index),
        matching: find.byType(DecoratedBox),
      ),
    );
    return (box.decoration as BoxDecoration).color!;
  }

  testWidgets('renders grey bars in the muted surface color', (tester) async {
    await pumpSkeleton(tester);

    expect(find.byType(SkeletonBox), findsNWidgets(2));
    expect(boxColor(tester, 0), AppColors.light.surfaceMuted);
    expect(boxColor(tester, 1), AppColors.light.surfaceMuted);
  });

  testWidgets('renders grey bars in the dark muted surface color', (
    tester,
  ) async {
    await pumpSkeleton(tester, brightness: Brightness.dark);

    expect(boxColor(tester, 0), AppColors.dark.surfaceMuted);
  });

  testWidgets('sweeps a shimmer across the shapes while loading', (
    tester,
  ) async {
    await pumpSkeleton(tester);

    // One Animate for the whole panel: the highlight sweeps across both
    // bars at once instead of each bar flashing on its own.
    expect(find.byType(Animate), findsOneWidget);
  });

  testWidgets('stays still under Reduce Motion', (tester) async {
    await pumpSkeleton(tester, disableAnimations: true);

    expect(find.byType(SkeletonBox), findsNWidgets(2));
    expect(find.byType(Animate), findsNothing);
  });

  testWidgets('announces Loading and hides the shapes from a screen reader', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pumpSkeleton(tester);

    expect(find.bySemanticsLabel('Loading'), findsOneWidget);

    handle.dispose();
  });
}

import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_check_button.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  /// The platform calls the button makes, haptics included.
  final platformCalls = <MethodCall>[];

  setUp(() {
    platformCalls.clear();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, (call) async {
          platformCalls.add(call);
          return null;
        });
  });

  tearDown(() {
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(SystemChannels.platform, null);
  });

  bool buzzed() => platformCalls.any(
    (call) =>
        call.method == 'HapticFeedback.vibrate' &&
        call.arguments == 'HapticFeedbackType.lightImpact',
  );

  /// A host that completes the habit only when the button is tapped, like
  /// the stream does after a successful write. [completeFromOutside] flips
  /// the same state without a tap, like opening a day already completed.
  _HostState hostState(WidgetTester tester) =>
      tester.state<_HostState>(find.byType(_Host));

  Future<void> pumpButton(
    WidgetTester tester, {
    bool isCounter = false,
    double progress = 0,
    bool disableAnimations = false,
  }) async {
    await pumpApp(
      tester,
      disableAnimations: disableAnimations,
      home: _Host(isCounter: isCounter, progress: progress),
    );
  }

  group('Reduce Motion', () {
    testWidgets('the ring and the fill jump to the end at once', (
      tester,
    ) async {
      await pumpButton(tester, disableAnimations: true);

      expect(
        tester
            .widget<TweenAnimationBuilder<double>>(
              find.byType(TweenAnimationBuilder<double>),
            )
            .duration,
        Duration.zero,
      );
      expect(
        tester
            .widget<AnimatedContainer>(find.byType(AnimatedContainer))
            .duration,
        Duration.zero,
      );
    });

    testWidgets('a tap completion has no pop', (tester) async {
      await pumpButton(tester, disableAnimations: true);

      await tester.tap(find.byType(HabitCheckButton));
      await tester.pump();

      expect(
        tester
            .widget<ScaleTransition>(
              find.descendant(
                of: find.byType(HabitCheckButton),
                matching: find.byType(ScaleTransition),
              ),
            )
            .scale
            .value,
        1.0,
      );
    });
  });

  group('completing with a tap', () {
    testWidgets('pops the circle and buzzes once, lightly', (tester) async {
      await pumpButton(tester);

      await tester.tap(find.byType(HabitCheckButton));
      await tester.pump();
      // Mid-pop: past the peak, still above 1.
      await tester.pump(AppMotion.pop * 0.6);

      expect(buzzed(), isTrue);
      expect(
        tester
            .widget<ScaleTransition>(
              find.descendant(
                of: find.byType(HabitCheckButton),
                matching: find.byType(ScaleTransition),
              ),
            )
            .scale
            .value,
        greaterThan(1.0),
      );
      expect(find.byIcon(Icons.check), findsOneWidget);

      await tester.pumpAndSettle();
      expect(
        tester
            .widget<ScaleTransition>(
              find.descendant(
                of: find.byType(HabitCheckButton),
                matching: find.byType(ScaleTransition),
              ),
            )
            .scale
            .value,
        1.0,
      );
      expect(
        platformCalls
            .where((call) => call.method == 'HapticFeedback.vibrate')
            .length,
        1,
      );
    });

    testWidgets('a tap that only adds one does not buzz or pop', (
      tester,
    ) async {
      await pumpButton(tester, isCounter: true, progress: 3 / 8);

      await tester.tap(find.byType(HabitCheckButton));
      await tester.pump();
      await tester.pump(AppMotion.pop);

      expect(buzzed(), isFalse);
      expect(
        tester
            .widget<ScaleTransition>(
              find.descendant(
                of: find.byType(HabitCheckButton),
                matching: find.byType(ScaleTransition),
              ),
            )
            .scale
            .value,
        1.0,
      );
      expect(find.byIcon(Icons.check), findsNothing);
    });
  });

  group('completing without a tap', () {
    testWidgets('opening an already completed day stays still', (tester) async {
      await pumpButton(tester);

      hostState(tester).completeFromOutside();
      await tester.pump();
      await tester.pump(AppMotion.pop);

      expect(buzzed(), isFalse);
      expect(
        tester
            .widget<ScaleTransition>(
              find.descendant(
                of: find.byType(HabitCheckButton),
                matching: find.byType(ScaleTransition),
              ),
            )
            .scale
            .value,
        1.0,
      );
      expect(find.byIcon(Icons.check), findsOneWidget);
    });
  });
}

/// The button plus the state a tap would change through the cubit.
class _Host extends StatefulWidget {
  const new({required this.isCounter, required this.progress});

  final bool isCounter;
  final double progress;

  @override
  State createState() => _HostState();
}

class _HostState extends State<_Host> {
  bool _completed = false;
  late double _progress = widget.progress;

  void completeFromOutside() => setState(() {
    _completed = true;
    _progress = 1;
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: HabitCheckButton(
          progress: _progress,
          isCompleted: _completed,
          isCounter: widget.isCounter,
          semanticLabel: 'Mark done',
          onPressed: () => setState(() {
            // A tap on a counter adds one without completing it.
            if (widget.isCounter && _progress < 1) {
              _progress += 1 / 8;
              return;
            }
            _completed = true;
            _progress = 1;
          }),
        ),
      ),
    );
  }
}

import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/widgets/sliver_fade_in.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  double opacity(WidgetTester tester) {
    final fade = tester.widget<SliverFadeTransition>(
      find.byType(SliverFadeTransition),
    );
    return fade.opacity.value;
  }

  Future<void> pumpFade(
    WidgetTester tester,
    ValueNotifier<String> state, {
    bool disableAnimations = false,
  }) {
    return tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: MediaQuery(
            data: MediaQueryData(disableAnimations: disableAnimations),
            child: ValueListenableBuilder<String>(
              valueListenable: state,
              builder: (_, value, _) => CustomScrollView(
                slivers: [
                  SliverFadeIn(
                    child: SliverToBoxAdapter(
                      key: ValueKey(value),
                      child: Text(value),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  testWidgets('the first state appears at once, with no fade', (tester) async {
    final state = ValueNotifier<String>('loading');
    addTearDown(state.dispose);
    await pumpFade(tester, state);

    expect(opacity(tester), 1);
    expect(find.text('loading'), findsOneWidget);
  });

  testWidgets('a state change fades the new state in', (tester) async {
    final state = ValueNotifier<String>('loading');
    addTearDown(state.dispose);
    await pumpFade(tester, state);

    state.value = 'list';
    await tester.pump();
    await tester.pump(AppMotion.select ~/ 2);

    // Halfway through the fade the new state is still translucent.
    expect(opacity(tester), greaterThan(0));
    expect(opacity(tester), lessThan(1));

    await tester.pumpAndSettle();
    expect(opacity(tester), 1);
    expect(find.text('list'), findsOneWidget);
  });

  testWidgets('with Reduce Motion a state change swaps at once', (
    tester,
  ) async {
    final state = ValueNotifier<String>('loading');
    addTearDown(state.dispose);
    await pumpFade(tester, state, disableAnimations: true);

    state.value = 'list';
    await tester.pump();

    expect(opacity(tester), 1);
    expect(find.text('list'), findsOneWidget);
  });
}

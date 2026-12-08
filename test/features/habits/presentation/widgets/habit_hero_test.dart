import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_icon_tile.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  testWidgets('a tile with a tag is a hero, without one it is not', (
    tester,
  ) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: HabitIconTile(
          iconKey: 'book',
          color: HabitColor.orange,
          heroTag: 'habit-icon-h1',
        ),
      ),
    );

    expect(find.byType(Hero), findsOneWidget);
    expect(tester.widget<Hero>(find.byType(Hero)).tag, 'habit-icon-h1');

    await pumpApp(
      tester,
      home: const Scaffold(
        body: HabitIconTile(iconKey: 'book', color: HabitColor.orange),
      ),
    );
    expect(find.byType(Hero), findsNothing);
  });

  testWidgets('with Reduce Motion the hero does not offer itself', (
    tester,
  ) async {
    await pumpApp(
      tester,
      disableAnimations: true,
      home: const Scaffold(
        body: HabitIconTile(
          iconKey: 'book',
          color: HabitColor.orange,
          heroTag: 'habit-icon-h1',
        ),
      ),
    );

    final mode = tester.widget<HeroMode>(find.byType(HeroMode));
    expect(mode.enabled, isFalse);
  });

  group('the same habit in two tabs', () {
    /// Two branches like the shell: the hidden one offstage with its
    /// tickers off, the open one with a button that pushes the details.
    Future<void> pumpShell(WidgetTester tester) async {
      await pumpApp(tester, home: const _ShellHost());
    }

    Future<void> openDetails(WidgetTester tester, {int branch = 0}) async {
      await tester.tap(find.byKey(ValueKey('open-$branch')));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 300));
    }

    testWidgets('opening from either tab flies without an exception', (
      tester,
    ) async {
      await pumpShell(tester);

      await openDetails(tester);
      expect(find.text('Details'), findsOneWidget);
      expect(tester.takeException(), isNull);

      // Back, switch to the other tab, open the same habit again.
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Switch tab'));
      await tester.pump();
      await openDetails(tester, branch: 1);
      expect(find.text('Details'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('without the guard the same push throws a duplicate tag', (
      tester,
    ) async {
      // The control: both branches offering the hero, like the shell
      // before the guard. This is why the guard exists.
      await pumpApp(tester, home: const _UnguardedHost());

      await tester.tap(find.text('Open details').first);
      await tester.pump();

      final error = tester.takeException();
      expect(error, isFlutterError);
      expect(
        (error as FlutterError).message,
        contains('multiple heroes that share the same tag'),
      );
    });
  });
}

/// The shell in miniature: an IndexedStack of two branches, the hidden one
/// offstage with tickers off, both showing the same habit's tile.
class _ShellHost extends StatefulWidget {
  const new();

  @override
  State<_ShellHost> createState() => _ShellHostState();
}

class _ShellHostState extends State<_ShellHost> {
  int _current = 0;

  Widget _branch(int index) {
    return Column(
      children: [
        HabitIconTile(
          iconKey: 'book',
          color: HabitColor.orange,
          heroTag: HabitIconTile.heroTagFor('h1'),
        ),
        TextButton(
          key: ValueKey('open-$index'),
          onPressed: () => Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => Scaffold(
                appBar: AppBar(
                  leading: const BackButton(),
                  title: const Text('Details'),
                ),
                body: HabitIconTile(
                  iconKey: 'book',
                  color: HabitColor.orange,
                  heroTag: HabitIconTile.heroTagFor('h1'),
                ),
              ),
            ),
          ),
          child: const Text('Open details'),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _current,
        children: [
          // Like the shell's branch container: the hidden branch is
          // offstage with its tickers off.
          for (final index in [0, 1])
            Offstage(
              offstage: _current != index,
              child: TickerMode(
                enabled: _current == index,
                child: _branch(index),
              ),
            ),
        ],
      ),
      floatingActionButton: FloatingActionButton(
        onPressed: () => setState(() => _current = 1 - _current),
        child: const Text('Switch tab'),
      ),
    );
  }
}

/// The same host without the offstage/ticker guard: both branches offer
/// the hero, so the push must throw.
class _UnguardedHost extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    Widget branch() {
      return Column(
        children: [
          HabitIconTile(
            iconKey: 'book',
            color: HabitColor.orange,
            heroTag: HabitIconTile.heroTagFor('h1'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(
                builder: (_) => Scaffold(
                  appBar: AppBar(title: const Text('Details')),
                  body: HabitIconTile(
                    iconKey: 'book',
                    color: HabitColor.orange,
                    heroTag: HabitIconTile.heroTagFor('h1'),
                  ),
                ),
              ),
            ),
            child: const Text('Open details'),
          ),
        ],
      );
    }

    return Scaffold(body: IndexedStack(children: [branch(), branch()]));
  }
}

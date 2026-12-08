import 'package:evolo/core/theme/app_motion.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/presentation/cubit/today_state.dart';
import 'package:evolo/features/habits/presentation/widgets/day_strip.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../../../helpers/pump_app.dart';

void main() {
  // Sunday 2026-11-22 is today. With a Saturday week start the strip shows
  // Nov 21 (Sat) .. Nov 27 (Fri); Nov 23..27 are in the future.
  CalendarDay nov(int day) => CalendarDay(2026, 11, day);

  final days = TodayState(
    today: nov(22),
    selectedDay: nov(22),
    weekStart: Weekday.saturday,
    firstSelectableDay: nov(1),
  ).days;

  late List<CalendarDay> selected;
  late int previousTaps;
  late int nextTaps;

  setUpAll(initializeTestLocales);

  setUp(() {
    selected = [];
    previousTaps = 0;
    nextTaps = 0;
  });

  DayStrip strip({bool canGoPrevious = true, bool canGoNext = true}) {
    return DayStrip(
      days: days,
      canGoPrevious: canGoPrevious,
      canGoNext: canGoNext,
      onSelectDay: selected.add,
      onPrevious: () => previousTaps++,
      onNext: () => nextTaps++,
    );
  }

  Future<void> pump(
    WidgetTester tester,
    Widget child, {
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
  }) {
    return pumpApp(
      tester,
      home: Scaffold(body: child),
      locale: locale,
      brightness: brightness,
      textScale: textScale,
    );
  }

  testWidgets('shows the seven days of the week with their numbers', (
    tester,
  ) async {
    await pump(tester, strip());

    for (final number in ['21', '22', '23', '24', '25', '26', '27']) {
      expect(find.text(number), findsOneWidget);
    }
  });

  testWidgets('tapping an open day reports it', (tester) async {
    await pump(tester, strip());

    await tester.tap(find.text('21'));

    expect(selected, [nov(21)]);
  });

  testWidgets('a future day cannot be opened', (tester) async {
    await pump(tester, strip());

    await tester.tap(find.text('25'));

    expect(selected, isEmpty);
  });

  testWidgets('day names are short in English, one letter in Arabic', (
    tester,
  ) async {
    await pump(tester, strip());
    expect(find.text('Sat'), findsOneWidget);
    expect(find.text('Wed'), findsOneWidget);

    await pump(tester, strip(), locale: const Locale('ar'));
    await tester.pumpAndSettle();
    expect(find.text('Sat'), findsNothing);
    expect(find.text('س'), findsOneWidget);
  });

  Future<void> swipe(WidgetTester tester, double dx) async {
    await tester.fling(find.byType(DayStrip), Offset(dx, 0), 1000);
    await tester.pumpAndSettle();
  }

  testWidgets('English: swiping right goes back, left goes on', (tester) async {
    await pump(tester, strip());

    await swipe(tester, 200);
    expect((previousTaps, nextTaps), (1, 0));

    await swipe(tester, -200);
    expect((previousTaps, nextTaps), (1, 1));
  });

  testWidgets('Arabic: the swipe directions are mirrored', (tester) async {
    await pump(tester, strip(), locale: const Locale('ar'));

    await swipe(tester, -200);
    expect((previousTaps, nextTaps), (1, 0));

    await swipe(tester, 200);
    expect((previousTaps, nextTaps), (1, 1));
  });

  testWidgets('a swipe does nothing when that week is closed', (tester) async {
    await pump(tester, strip(canGoPrevious: false, canGoNext: false));

    await swipe(tester, 200);
    await swipe(tester, -200);

    expect((previousTaps, nextTaps), (0, 0));
  });

  /// The labels of the custom actions of the first day cell.
  List<String> actionLabels(WidgetTester tester) => [
    for (final widget in tester.widgetList<Semantics>(
      find.descendant(
        of: find.byType(DayStrip),
        matching: find.byType(Semantics),
      ),
    ))
      if (widget.properties.customSemanticsActions case final actions?)
        for (final action in actions.keys) action.label!,
  ].take(2).toList();

  testWidgets('screen readers get the week actions', (tester) async {
    await pump(tester, strip());

    expect(actionLabels(tester), ['Previous week', 'Next week']);
  });

  testWidgets('no week actions when both weeks are closed', (tester) async {
    await pump(tester, strip(canGoPrevious: false, canGoNext: false));

    expect(actionLabels(tester), isEmpty);
  });

  group('keyboard week navigation', () {
    /// Focus the strip: it is the only focusable widget on screen.
    Future<void> focusStrip(WidgetTester tester) async {
      FocusScope.of(tester.element(find.byType(DayStrip))).nextFocus();
      await tester.pump();
    }

    testWidgets('the left arrow shows the previous week', (tester) async {
      await pump(tester, strip());
      await focusStrip(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();

      expect((previousTaps, nextTaps), (1, 0));
    });

    testWidgets('the right arrow shows the next week', (tester) async {
      await pump(tester, strip());
      await focusStrip(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();

      expect((previousTaps, nextTaps), (0, 1));
    });

    testWidgets('a closed week does not open from the keyboard', (
      tester,
    ) async {
      await pump(tester, strip(canGoPrevious: false));
      await focusStrip(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();

      expect((previousTaps, nextTaps), (0, 0));
    });

    testWidgets('in Arabic the arrows mirror', (tester) async {
      await pump(tester, strip(), locale: const Locale('ar'));
      await focusStrip(tester);

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowRight);
      await tester.pump();
      expect((previousTaps, nextTaps), (1, 0));

      await tester.sendKeyEvent(LogicalKeyboardKey.arrowLeft);
      await tester.pump();
      expect((previousTaps, nextTaps), (1, 1));
    });
  });

  testWidgets('each day has a full-date label for screen readers', (
    tester,
  ) async {
    final handle = tester.ensureSemantics();
    await pump(tester, strip());

    expect(find.bySemanticsLabel('Sunday, November 22'), findsOneWidget);
    expect(find.bySemanticsLabel('Saturday, November 21'), findsOneWidget);

    handle.dispose();
  });

  group('fits a 360 wide phone without overflow', () {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      for (final brightness in Brightness.values) {
        for (final scale in [1.0, 1.5]) {
          testWidgets('${locale.languageCode} ${brightness.name} x$scale', (
            tester,
          ) async {
            await pump(
              tester,
              strip(),
              locale: locale,
              brightness: brightness,
              textScale: scale,
            );

            expect(tester.takeException(), isNull);
          });
        }
      }
    }
  });

  testWidgets('Arabic mirrors the strip: Saturday is on the right', (
    tester,
  ) async {
    await pump(tester, strip(), locale: const Locale('ar'));

    final saturday = tester.getCenter(find.text('21'));
    final friday = tester.getCenter(find.text('27'));

    expect(saturday.dx, greaterThan(friday.dx));
  });

  group('the week slides', () {
    // The week after Nov 21..27: Nov 28 (Sat) .. Dec 4 (Fri).
    final nextWeek = TodayState(
      today: nov(29),
      selectedDay: nov(29),
      weekStart: Weekday.saturday,
      firstSelectableDay: nov(1),
    ).days;

    /// A strip whose week can change under it, like the cubit does on swipe.
    Future<void> pumpChanging(
      WidgetTester tester,
      ValueNotifier<List<TodayDay>> weeks, {
      Locale locale = const Locale('en'),
      bool disableAnimations = false,
    }) {
      return pumpApp(
        tester,
        locale: locale,
        disableAnimations: disableAnimations,
        home: Scaffold(
          body: ValueListenableBuilder<List<TodayDay>>(
            valueListenable: weeks,
            builder: (_, value, _) => DayStrip(
              days: value,
              canGoPrevious: true,
              canGoNext: true,
              onSelectDay: selected.add,
              onPrevious: () => previousTaps++,
              onNext: () => nextTaps++,
            ),
          ),
        ),
      );
    }

    /// The slide of the incoming week, mid-flight.
    double incomingDx(WidgetTester tester, CalendarDay firstDay) {
      final slide = tester.widget<SlideTransition>(
        find
            .ancestor(
              // The row's key is ValueKey<CalendarDay?> (firstDay is nullable).
              of: find.byKey(ValueKey<CalendarDay?>(firstDay)),
              matching: find.byType(SlideTransition),
            )
            .first,
      );
      return slide.position.value.dx;
    }

    testWidgets('the next week slides in from the end side', (tester) async {
      final weeks = ValueNotifier<List<TodayDay>>(days);
      addTearDown(weeks.dispose);
      await pumpChanging(tester, weeks);

      weeks.value = nextWeek;
      await tester.pump();
      await tester.pump(AppMotion.select ~/ 2);

      // Mid-slide: both weeks are on screen, the new one still coming in
      // from the right in English.
      expect(find.text('21'), findsOneWidget);
      expect(find.text('28'), findsOneWidget);
      expect(incomingDx(tester, nov(28)), greaterThan(0));

      await tester.pumpAndSettle();
      expect(find.text('21'), findsNothing);
      expect(find.text('28'), findsOneWidget);
    });

    testWidgets('the previous week slides in from the start side', (
      tester,
    ) async {
      final weeks = ValueNotifier<List<TodayDay>>(nextWeek);
      addTearDown(weeks.dispose);
      await pumpChanging(tester, weeks);

      weeks.value = days;
      await tester.pump();
      await tester.pump(AppMotion.select ~/ 2);

      expect(find.text('28'), findsOneWidget);
      expect(find.text('21'), findsOneWidget);
      expect(incomingDx(tester, nov(21)), lessThan(0));

      await tester.pumpAndSettle();
      expect(find.text('28'), findsNothing);
    });

    testWidgets('in Arabic the slide mirrors', (tester) async {
      final weeks = ValueNotifier<List<TodayDay>>(days);
      addTearDown(weeks.dispose);
      await pumpChanging(tester, weeks, locale: const Locale('ar'));

      weeks.value = nextWeek;
      await tester.pump();
      await tester.pump(AppMotion.select ~/ 2);

      // The next week comes in from the left in Arabic.
      expect(incomingDx(tester, nov(28)), lessThan(0));
    });

    testWidgets('with Reduce Motion the week swaps at once', (tester) async {
      final weeks = ValueNotifier<List<TodayDay>>(days);
      addTearDown(weeks.dispose);
      await pumpChanging(tester, weeks, disableAnimations: true);

      weeks.value = nextWeek;
      await tester.pump();

      expect(find.text('21'), findsNothing);
      expect(find.text('28'), findsOneWidget);
    });
  });
}

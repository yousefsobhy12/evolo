import 'dart:async';

import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/features/reminders/presentation/utils/notification_navigation.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';

void main() {
  group('shouldOpenToday', () {
    test('is true on the tabs and the details screen', () {
      for (final path in [
        AppRoutes.today,
        AppRoutes.allHabits,
        AppRoutes.stats,
        AppRoutes.profile,
        AppRoutes.habitDetails('h1'),
      ]) {
        expect(shouldOpenToday(path), isTrue, reason: path);
      }
    });

    test('is false on the new habit form', () {
      expect(shouldOpenToday(AppRoutes.newHabit), isFalse);
    });

    test('is false on the edit form of any habit', () {
      expect(shouldOpenToday(AppRoutes.editHabit('h1')), isFalse);
      expect(shouldOpenToday(AppRoutes.editHabit('a b')), isFalse);
    });
  });

  group('openTodayFromNotification', () {
    late GoRouter router;

    setUp(() {
      Widget page(String name) => Text(name);
      router = GoRouter(
        routes: [
          GoRoute(path: AppRoutes.today, builder: (_, _) => page('today')),
          GoRoute(path: AppRoutes.profile, builder: (_, _) => page('profile')),
          GoRoute(path: AppRoutes.newHabit, builder: (_, _) => page('new')),
          GoRoute(
            path: AppRoutes.editHabitPattern,
            builder: (_, _) => page('edit'),
          ),
        ],
      );
    });

    tearDown(() => router.dispose());

    Future<void> pumpRouter(WidgetTester tester) => tester.pumpWidget(
      Directionality(
        textDirection: TextDirection.ltr,
        child: Router.withConfig(config: router),
      ),
    );

    /// The screen on top, pushed or not (`uri` ignores pushed screens).
    String currentPath() =>
        router.routerDelegate.currentConfiguration.last.matchedLocation;

    testWidgets('goes to Today from another tab', (tester) async {
      await pumpRouter(tester);
      router.go(AppRoutes.profile);
      await tester.pumpAndSettle();

      openTodayFromNotification(router);
      await tester.pumpAndSettle();

      expect(currentPath(), AppRoutes.today);
      expect(find.text('today'), findsOneWidget);
    });

    testWidgets('keeps the new habit form open', (tester) async {
      await pumpRouter(tester);
      unawaited(router.push(AppRoutes.newHabit));
      await tester.pumpAndSettle();

      openTodayFromNotification(router);
      await tester.pumpAndSettle();

      expect(currentPath(), AppRoutes.newHabit);
      expect(find.text('new'), findsOneWidget);
    });

    testWidgets('keeps the edit form open', (tester) async {
      await pumpRouter(tester);
      unawaited(router.push(AppRoutes.editHabit('h1')));
      await tester.pumpAndSettle();

      openTodayFromNotification(router);
      await tester.pumpAndSettle();

      expect(currentPath(), AppRoutes.editHabit('h1'));
      expect(find.text('edit'), findsOneWidget);
    });
  });
}

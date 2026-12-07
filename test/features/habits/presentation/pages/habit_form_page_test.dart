import 'dart:async';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/widgets/circle_icon_button.dart';
import 'package:evolo/core/widgets/evolo_button.dart';
import 'package:evolo/core/widgets/glass_dialog.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:evolo/features/habits/domain/entities/habit.dart';
import 'package:evolo/features/habits/domain/entities/habit_color.dart';
import 'package:evolo/features/habits/domain/entities/habit_schedule.dart';
import 'package:evolo/features/habits/domain/entities/reminder_time.dart';
import 'package:evolo/features/habits/domain/repositories/habit_repository.dart';
import 'package:evolo/features/habits/presentation/cubit/habit_form_cubit.dart';
import 'package:evolo/features/habits/presentation/pages/habit_form_page.dart';
import 'package:evolo/features/habits/presentation/utils/habit_icons.dart';
import 'package:evolo/features/habits/presentation/widgets/calendar_illustration.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_appearance_field.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_color_picker.dart';
import 'package:evolo/features/habits/presentation/widgets/habit_icon_picker.dart';
import 'package:evolo/features/habits/presentation/widgets/weekday_picker.dart';
import 'package:evolo/features/reminders/domain/entities/notification_status.dart';
import 'package:evolo/features/reminders/domain/services/reminder_scheduler.dart';
import 'package:evolo/features/reminders/presentation/cubit/reminder_permission_cubit.dart';
import 'package:evolo/features/reminders/presentation/widgets/habit_reminder_field.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/pump_app.dart';

class MockHabitRepository extends Mock implements HabitRepository;

class MockReminderScheduler extends Mock implements ReminderScheduler;

void main() {
  // The habit used by the edit-mode tests.
  final stored = Habit(
    id: 'h1',
    name: 'Read',
    iconKey: 'book',
    color: HabitColor.green,
    dailyTarget: 2,
    schedule: HabitSchedule(const {Weekday.monday, Weekday.friday}),
    createdAt: DateTime(2026, 11, 1, 9),
  );

  late MockHabitRepository repository;

  setUpAll(() async {
    await initializeTestLocales();
    registerFallbackValue(HabitColor.orange);
    registerFallbackValue(HabitSchedule.everyDay());
    registerFallbackValue(stored);
  });

  late MockReminderScheduler scheduler;

  void stubNotifications({required bool allowed}) {
    when(scheduler.checkStatus).thenAnswer(
      (_) async => Right<Failure, NotificationStatus>(
        NotificationStatus(
          notificationsAllowed: allowed,
          exactAlarmsAllowed: true,
        ),
      ),
    );
    when(scheduler.requestNotificationPermission)
        .thenAnswer((_) async => Right<Failure, bool>(allowed));
  }

  setUp(() {
    repository = MockHabitRepository();
    scheduler = MockReminderScheduler();
    stubNotifications(allowed: true);
    when(scheduler.openNotificationSettings)
        .thenAnswer((_) async => const Right<Failure, Unit>(unit));
  });

  // `any()` calls have to run inside when() / verify(), hence the closure.
  Future<Either<Failure, Habit>> anyCreate() => repository.createHabit(
    name: any(named: 'name'),
    iconKey: any(named: 'iconKey'),
    color: any(named: 'color'),
    dailyTarget: any(named: 'dailyTarget'),
    schedule: any(named: 'schedule'),
  );

  void stubGet(Either<Failure, Habit> result) =>
      when(() => repository.getHabit('h1')).thenAnswer((_) async => result);

  /// Not pumpAndSettle: a focused text field and a spinner can keep asking
  /// for frames, so the tree may never "settle". A few fixed frames are
  /// enough for route, dialog and SnackBar transitions.
  Future<void> settle(WidgetTester tester) async {
    for (var i = 0; i < 4; i++) {
      await tester.pump(const Duration(milliseconds: 400));
    }
  }

  /// Pushes the form on top of a stub home, so the page has somewhere to
  /// close to. The default view is tall so that the whole lazy list is built;
  /// the overflow tests pass the real phone size.
  Future<void> openForm(
    WidgetTester tester, {
    String? habitId,
    Locale locale = const Locale('en'),
    Brightness brightness = Brightness.light,
    double textScale = 1,
    Size size = const Size(360, 2000),
  }) async {
    Widget form(BuildContext context, GoRouterState state) => MultiBlocProvider(
      providers: [
        BlocProvider(
          create: (_) => HabitFormCubit(
            repository,
            defaultIconKey: HabitIcons.keys.first,
            habitId: state.pathParameters['id'],
          ),
        ),
        BlocProvider(create: (_) => ReminderPermissionCubit(scheduler)),
      ],
      child: const HabitFormPage(),
    );

    final router = GoRouter(
      routes: [
        GoRoute(
          path: AppRoutes.today,
          builder: (context, state) => const _HomeStub(),
        ),
        GoRoute(path: AppRoutes.newHabit, builder: form),
        GoRoute(path: AppRoutes.editHabitPattern, builder: form),
      ],
    );
    addTearDown(router.dispose);

    await pumpApp(
      tester,
      router: router,
      locale: locale,
      brightness: brightness,
      textScale: textScale,
      size: size,
    );
    unawaited(
      router.push<void>(
        habitId == null ? AppRoutes.newHabit : AppRoutes.editHabit(habitId),
      ),
    );
    await settle(tester);
  }

  TextField nameField(WidgetTester tester) =>
      tester.widget<TextField>(find.byType(TextField));

  Finder closeButton() => find.byType(CircleIconButton);

  group('the design', () {
    testWidgets('has a big title, a close button and the calendar', (
      tester,
    ) async {
      await openForm(tester);

      expect(find.byType(AppBar), findsNothing);
      expect(closeButton(), findsOneWidget);
      expect(find.byTooltip('Close'), findsOneWidget);
      expect(find.byType(CalendarIllustration), findsOneWidget);
      expect(find.text('Set a goal'), findsOneWidget);
      expect(find.text('Repeat days'), findsOneWidget);
      expect(find.text('Save Habit'), findsOneWidget);
    });

    testWidgets('the name label is above the field, not inside it', (
      tester,
    ) async {
      await openForm(tester);

      expect(nameField(tester).decoration!.labelText, isNull);
      expect(
        tester.getBottomLeft(find.text('Name')).dy,
        lessThan(tester.getTopLeft(find.byType(TextField)).dy),
      );
    });

    testWidgets('the field has a line for focus and errors only', (
      tester,
    ) async {
      await openForm(tester);

      final theme = Theme.of(tester.element(find.byType(TextField)))
          .inputDecorationTheme;
      expect(theme.enabledBorder!.borderSide, BorderSide.none);
      expect(theme.disabledBorder!.borderSide, BorderSide.none);
      expect(theme.focusedBorder!.borderSide.width, 2);
      expect(theme.errorBorder!.borderSide.width, 1);
    });

    testWidgets('the pickers are not on the page itself', (tester) async {
      await openForm(tester);

      expect(find.byType(HabitIconPicker), findsNothing);
      expect(find.byType(HabitColorPicker), findsNothing);
    });
  });

  group('icon and color sheet', () {
    testWidgets('the sheet is glass with a top-only radius', (tester) async {
      await openForm(tester);

      await tester.tap(find.byType(HabitAppearanceField));
      await settle(tester);

      final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
      expect(
        surface.borderRadius,
        const BorderRadius.vertical(top: Radius.circular(AppRadius.glass)),
      );
      expect(find.byType(BackdropFilter), findsOneWidget);
    });

    testWidgets('a choice shows on the form and is saved', (tester) async {
      when(anyCreate).thenAnswer((_) async => Right<Failure, Habit>(stored));
      await openForm(tester);
      await tester.enterText(find.byType(TextField), 'Gym');
      await tester.pump();

      await tester.tap(find.byType(HabitAppearanceField));
      await settle(tester);
      await tester.tap(find.byKey(const ValueKey('color-pink')));
      await tester.pump();
      await tester.ensureVisible(find.byKey(const ValueKey('icon-book')));
      await tester.pump();
      await tester.tap(find.byKey(const ValueKey('icon-book')));
      await tester.pump();
      await tester.tap(find.text('Done'));
      await settle(tester);

      expect(find.byType(HabitIconPicker), findsNothing);
      final field = tester.widget<HabitAppearanceField>(
        find.byType(HabitAppearanceField),
      );
      expect(field.iconKey, 'book');
      expect(field.color, HabitColor.pink);
      expect(find.text('Reading, Pink'), findsOneWidget);

      await tester.tap(find.byType(EvoloButton));
      await settle(tester);

      verify(
        () => repository.createHabit(
          name: 'Gym',
          iconKey: 'book',
          color: HabitColor.pink,
          dailyTarget: 1,
          schedule: HabitSchedule.everyDay(),
        ),
      ).called(1);
    });

    for (final scale in [1.0, 1.5]) {
      testWidgets('fits a 360 wide phone in Arabic Dark x$scale', (
        tester,
      ) async {
        await openForm(
          tester,
          locale: const Locale('ar'),
          brightness: Brightness.dark,
          textScale: scale,
          size: const Size(360, 640),
        );

        await tester.ensureVisible(find.byType(HabitAppearanceField));
        await tester.pump();
        await tester.tap(find.byType(HabitAppearanceField));
        await settle(tester);

        expect(find.byType(HabitIconPicker), findsOneWidget);
        // Done is outside the scroll, so it is always on screen.
        await tester.tap(find.text('تم'));
        await settle(tester);

        expect(find.byType(HabitIconPicker), findsNothing);
        expect(tester.takeException(), isNull);
      });
    }
  });

  group('reminder', () {
    const warning = 'Notifications are off, so this reminder will not show.';

    Future<void> switchOn(WidgetTester tester) async {
      await tester.tap(find.byType(SwitchListTile));
      await settle(tester);
    }

    testWidgets('is off at first and asks for nothing', (tester) async {
      await openForm(tester);

      expect(find.text('Remind me'), findsOneWidget);
      expect(find.text('Time'), findsNothing);
      verifyNever(scheduler.checkStatus);
      verifyNever(scheduler.requestNotificationPermission);
    });

    testWidgets('switching on shows 9:00 and saves it', (tester) async {
      when(
        () => repository.createHabit(
          name: 'Gym',
          iconKey: HabitIcons.keys.first,
          color: HabitColor.orange,
          dailyTarget: 1,
          schedule: HabitSchedule.everyDay(),
          reminderTime: ReminderTime(9, 0),
        ),
      ).thenAnswer((_) async => Right<Failure, Habit>(stored));
      await openForm(tester);
      await tester.enterText(find.byType(TextField), 'Gym');
      await tester.pump();

      await switchOn(tester);

      expect(find.text('Time'), findsOneWidget);
      expect(find.textContaining('9:00'), findsOneWidget);
      expect(find.text(warning), findsNothing);

      await tester.tap(find.byType(EvoloButton));
      await settle(tester);

      expect(find.byType(HabitFormPage), findsNothing);
    });

    testWidgets('the time row opens the time picker', (tester) async {
      await openForm(tester);
      await switchOn(tester);

      await tester.tap(find.text('Time'));
      await settle(tester);

      expect(find.byType(TimePickerDialog), findsOneWidget);
    });

    testWidgets('a refusal keeps it on, with a way to the settings', (
      tester,
    ) async {
      stubNotifications(allowed: false);
      await openForm(tester);

      await switchOn(tester);

      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).value,
        isTrue,
      );
      expect(find.text(warning), findsOneWidget);
      await tester.tap(find.text('Open settings'));
      verify(scheduler.openNotificationSettings).called(1);
    });

    testWidgets('coming back from the settings removes the warning', (
      tester,
    ) async {
      stubNotifications(allowed: false);
      await openForm(tester);
      await switchOn(tester);

      stubNotifications(allowed: true);
      [
        AppLifecycleState.inactive,
        AppLifecycleState.hidden,
        AppLifecycleState.paused,
        AppLifecycleState.hidden,
        AppLifecycleState.inactive,
        AppLifecycleState.resumed,
      ].forEach(tester.binding.handleAppLifecycleStateChanged);
      await settle(tester);

      expect(find.text(warning), findsNothing);
    });

    testWidgets('a stored reminder is shown without asking', (tester) async {
      stubNotifications(allowed: false);
      stubGet(
        Right<Failure, Habit>(
          stored.copyWith(reminderTime: () => ReminderTime(18, 30)),
        ),
      );

      await openForm(tester, habitId: 'h1');

      expect(find.textContaining('6:30'), findsOneWidget);
      expect(find.text(warning), findsOneWidget);
      verifyNever(scheduler.requestNotificationPermission);
    });

    testWidgets('a failed permission check shows a neutral hint', (
      tester,
    ) async {
      const hint =
          "We couldn't check the notification permission, so this reminder may not show.";
      when(scheduler.checkStatus).thenAnswer(
        (_) async =>
            const Left<Failure, NotificationStatus>(UnexpectedFailure()),
      );
      stubGet(
        Right<Failure, Habit>(
          stored.copyWith(reminderTime: () => ReminderTime(18, 30)),
        ),
      );

      await openForm(tester, habitId: 'h1');

      expect(find.textContaining('6:30'), findsOneWidget);
      expect(find.text(hint), findsOneWidget);
      // Neutral, not the denied warning: no error icon, no settings button.
      expect(find.byIcon(Icons.info_outline), findsOneWidget);
      expect(find.byIcon(Icons.notifications_off_outlined), findsNothing);
      expect(find.text(warning), findsNothing);
      expect(find.text('Open settings'), findsNothing);
    });

    testWidgets('the hint fits a 360 wide phone in Arabic Dark x1.5', (
      tester,
    ) async {
      when(scheduler.checkStatus).thenAnswer(
        (_) async =>
            const Left<Failure, NotificationStatus>(UnexpectedFailure()),
      );
      stubGet(
        Right<Failure, Habit>(
          stored.copyWith(reminderTime: () => ReminderTime(18, 30)),
        ),
      );

      await openForm(
        tester,
        habitId: 'h1',
        locale: const Locale('ar'),
        brightness: Brightness.dark,
        textScale: 1.5,
        size: const Size(360, 800),
      );

      await tester.scrollUntilVisible(
        find.text('تعذّر التحقق من إذن الإشعارات، فقد لا يظهر هذا التذكير.'),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pump();

      expect(
        find.text('تعذّر التحقق من إذن الإشعارات، فقد لا يظهر هذا التذكير.'),
        findsOneWidget,
      );
      expect(tester.takeException(), isNull);
    });

    testWidgets('appears at once with Reduce Motion', (tester) async {
      tester.platformDispatcher.accessibilityFeaturesTestValue =
          const FakeAccessibilityFeatures(disableAnimations: true);
      addTearDown(
        tester.platformDispatcher.clearAccessibilityFeaturesTestValue,
      );
      await openForm(tester);

      expect(
        find.descendant(
          of: find.byType(HabitReminderField),
          matching: find.byType(AnimatedSize),
        ),
        findsNothing,
      );
    });

    testWidgets('fits a 360 wide phone in Arabic x1.5', (tester) async {
      stubNotifications(allowed: false);
      await openForm(
        tester,
        locale: const Locale('ar'),
        textScale: 1.5,
        size: const Size(360, 640),
      );

      await tester.scrollUntilVisible(
        find.byType(SwitchListTile),
        200,
        scrollable: find
            .descendant(
              of: find.byType(ListView),
              matching: find.byType(Scrollable),
            )
            .first,
      );
      await tester.pump();
      await tester.ensureVisible(find.byType(SwitchListTile));
      await tester.pump();
      await switchOn(tester);
      await tester.drag(find.byType(ListView), const Offset(0, -600));
      await settle(tester);

      expect(find.text('فتح الإعدادات'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('select all days', () {
    testWidgets('clears every day, then selects them all again', (
      tester,
    ) async {
      await openForm(tester);
      expect(find.byIcon(Icons.check_box), findsOneWidget);

      await tester.tap(find.text('Select all'));
      await settle(tester);

      expect(find.byIcon(Icons.check_box_outline_blank), findsOneWidget);
      expect(find.text('Pick at least one day'), findsOneWidget);

      await tester.tap(find.text('Select all'));
      await settle(tester);

      expect(find.byIcon(Icons.check_box), findsOneWidget);
      expect(find.text('Every day'), findsOneWidget);
    });
  });

  group('adding', () {
    testWidgets('opens clean: title, no error and no delete button', (
      tester,
    ) async {
      await openForm(tester);

      expect(find.text('New habit'), findsOneWidget);
      expect(find.text('Give your habit a name'), findsNothing);
      expect(find.text('Delete habit'), findsNothing);
    });

    testWidgets('Save without a name shows the error and creates nothing', (
      tester,
    ) async {
      await openForm(tester);

      await tester.tap(find.byType(EvoloButton));
      await settle(tester);

      expect(find.text('Give your habit a name'), findsOneWidget);
      expect(find.byType(HabitFormPage), findsOneWidget);
      verifyNever(anyCreate);
    });

    testWidgets('Save creates with the trimmed name, then closes', (
      tester,
    ) async {
      when(anyCreate).thenAnswer((_) async => Right<Failure, Habit>(stored));
      await openForm(tester);

      await tester.enterText(find.byType(TextField), '  Drink water  ');
      await tester.pump();
      await tester.tap(find.byType(EvoloButton));
      await settle(tester);

      verify(
        () => repository.createHabit(
          name: 'Drink water',
          iconKey: HabitIcons.keys.first,
          color: HabitColor.orange,
          dailyTarget: 1,
          schedule: HabitSchedule.everyDay(),
        ),
      ).called(1);
      expect(find.byType(HabitFormPage), findsNothing);
      expect(find.byType(_HomeStub), findsOneWidget);
      expect(find.text('Habit added'), findsOneWidget);
    });

    testWidgets('shows the counter and the too-long error', (tester) async {
      await openForm(tester);

      await tester.enterText(find.byType(TextField), 'Hello');
      await settle(tester);

      expect(find.text('5/50'), findsOneWidget);
      expect(find.text('Up to 50 characters'), findsNothing);

      await tester.enterText(find.byType(TextField), 'a' * 51);
      await settle(tester);

      expect(find.text('51/50'), findsOneWidget);
      expect(find.text('Up to 50 characters'), findsOneWidget);
    });

    testWidgets('while saving: a spinner, no second save and no back', (
      tester,
    ) async {
      final completer = Completer<Either<Failure, Habit>>();
      when(anyCreate).thenAnswer((_) => completer.future);
      await openForm(tester);

      await tester.enterText(find.byType(TextField), 'Gym');
      await tester.pump();
      await tester.tap(find.byType(EvoloButton));
      await tester.pump();

      expect(
        find.descendant(
          of: find.byType(EvoloButton),
          matching: find.byType(CircularProgressIndicator),
        ),
        findsOneWidget,
      );

      await tester.tap(find.byType(EvoloButton));
      await tester.tap(closeButton());
      // The system back is blocked too.
      await tester.binding.handlePopRoute();
      await settle(tester);

      expect(find.byType(HabitFormPage), findsOneWidget);
      expect(find.byType(GlassDialog), findsNothing);
      verify(anyCreate).called(1);

      completer.complete(Right<Failure, Habit>(stored));
      await settle(tester);

      expect(find.byType(HabitFormPage), findsNothing);
    });

    testWidgets('a failed save keeps the text and shows a SnackBar', (
      tester,
    ) async {
      when(
        anyCreate,
      ).thenAnswer((_) async => const Left<Failure, Habit>(DatabaseFailure()));
      await openForm(tester);

      await tester.enterText(find.byType(TextField), 'Gym');
      await tester.pump();
      await tester.tap(find.byType(EvoloButton));
      await settle(tester);

      expect(find.byType(HabitFormPage), findsOneWidget);
      expect(find.textContaining('save that change'), findsOneWidget);
      expect(nameField(tester).controller!.text, 'Gym');
    });

    testWidgets('the field direction follows the typed language', (
      tester,
    ) async {
      await openForm(tester);

      await tester.enterText(find.byType(TextField), 'قراءة');
      await tester.pump();
      expect(nameField(tester).textDirection, TextDirection.rtl);

      await tester.enterText(find.byType(TextField), 'Read');
      await tester.pump();
      expect(nameField(tester).textDirection, TextDirection.ltr);

      // No letters yet: the direction of the app applies.
      await tester.enterText(find.byType(TextField), '123');
      await tester.pump();
      expect(nameField(tester).textDirection, isNull);
    });
  });

  group('editing', () {
    testWidgets('fills the name and shows the delete button', (tester) async {
      stubGet(Right<Failure, Habit>(stored));

      await openForm(tester, habitId: 'h1');

      expect(find.text('Edit habit'), findsOneWidget);
      expect(nameField(tester).controller!.text, 'Read');
      expect(find.text('Delete habit'), findsOneWidget);
    });

    testWidgets('Save updates the habit, then closes', (tester) async {
      stubGet(Right<Failure, Habit>(stored));
      when(() => repository.updateHabit(any()))
          .thenAnswer((_) async => const Right<Failure, Unit>(unit));
      await openForm(tester, habitId: 'h1');

      await tester.enterText(find.byType(TextField), 'Read more');
      await tester.pump();
      await tester.tap(find.byType(EvoloButton));
      await settle(tester);

      verify(() => repository.updateHabit(stored.copyWith(name: 'Read more')))
          .called(1);
      expect(find.byType(HabitFormPage), findsNothing);
      expect(find.text('Changes saved'), findsOneWidget);
    });

    testWidgets('delete asks first, then deletes and confirms', (tester) async {
      stubGet(Right<Failure, Habit>(stored));
      when(() => repository.deleteHabit('h1'))
          .thenAnswer((_) async => const Right<Failure, Unit>(unit));
      await openForm(tester, habitId: 'h1');

      // The dialog names the stored habit, not the unsaved edit.
      await tester.enterText(find.byType(TextField), 'Something else');
      await tester.pump();
      await tester.tap(find.text('Delete habit'));
      await settle(tester);

      expect(find.text('Delete Read?'), findsOneWidget);
      expect(find.byType(GlassDialog), findsOneWidget);
      expect(find.byType(GlassSurface), findsOneWidget);
      expect(find.byType(BackdropFilter), findsOneWidget);
      verifyNever(() => repository.deleteHabit(any()));

      await tester.tap(find.text('Delete'));
      await settle(tester);

      verify(() => repository.deleteHabit('h1')).called(1);
      expect(find.byType(HabitFormPage), findsNothing);
      expect(find.text('Habit deleted'), findsOneWidget);
    });

    testWidgets('cancelling the delete dialog deletes nothing', (tester) async {
      stubGet(Right<Failure, Habit>(stored));
      await openForm(tester, habitId: 'h1');

      await tester.tap(find.text('Delete habit'));
      await settle(tester);
      await tester.tap(find.text('Cancel'));
      await settle(tester);

      expect(find.byType(GlassDialog), findsNothing);
      expect(find.byType(HabitFormPage), findsOneWidget);
      verifyNever(() => repository.deleteHabit(any()));
    });
  });

  group('leaving', () {
    testWidgets('back on an untouched form closes without asking', (
      tester,
    ) async {
      await openForm(tester);

      await tester.tap(closeButton());
      await settle(tester);

      expect(find.byType(GlassDialog), findsNothing);
      expect(find.byType(HabitFormPage), findsNothing);
    });

    testWidgets('back with changes asks: keep editing or discard', (
      tester,
    ) async {
      await openForm(tester, locale: const Locale('ar'));
      await tester.enterText(find.byType(TextField), 'رياضة');
      await tester.pump();

      await tester.tap(closeButton());
      await settle(tester);
      expect(find.text('تجاهل التغييرات؟'), findsOneWidget);

      await tester.tap(find.text('متابعة التعديل'));
      await settle(tester);
      expect(find.byType(HabitFormPage), findsOneWidget);
      expect(nameField(tester).controller!.text, 'رياضة');

      await tester.tap(closeButton());
      await settle(tester);
      await tester.tap(find.text('تجاهل'));
      await settle(tester);

      expect(find.byType(HabitFormPage), findsNothing);
      verifyNever(anyCreate);
    });
  });

  group('the system back', () {
    testWidgets('with changes it asks before leaving', (tester) async {
      await openForm(tester);
      await tester.enterText(find.byType(TextField), 'Gym');
      await tester.pump();

      await tester.binding.handlePopRoute();
      await settle(tester);

      expect(find.text('Discard changes?'), findsOneWidget);
      expect(find.byType(HabitFormPage), findsOneWidget);
    });
  });

  group('loading problems', () {
    testWidgets('shows a spinner while loading, with the header still there', (
      tester,
    ) async {
      final loading = Completer<Either<Failure, Habit>>();
      when(() => repository.getHabit('h1')).thenAnswer((_) => loading.future);
      await openForm(tester, habitId: 'h1');

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(closeButton(), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      loading.complete(Right<Failure, Habit>(stored));
      await settle(tester);

      expect(find.byType(CircularProgressIndicator), findsNothing);
      expect(nameField(tester).controller!.text, 'Read');
    });

    testWidgets('a missing habit says so and Go back closes', (tester) async {
      stubGet(const Left<Failure, Habit>(NotFoundFailure()));
      await openForm(tester, habitId: 'h1', locale: const Locale('ar'));

      expect(find.text('هذه العادة لم تعد موجودة'), findsOneWidget);
      expect(find.text('ربما تم حذفها.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.text('رجوع'));
      await settle(tester);

      expect(find.byType(HabitFormPage), findsNothing);
    });

    testWidgets('a missing habit says so in English and Go back closes', (
      tester,
    ) async {
      stubGet(const Left<Failure, Habit>(NotFoundFailure()));
      await openForm(tester, habitId: 'h1');

      expect(find.text('This habit is gone'), findsOneWidget);
      expect(find.text('It may have been deleted.'), findsOneWidget);
      expect(find.byType(TextField), findsNothing);

      await tester.tap(find.text('Go back'));
      await settle(tester);

      expect(find.byType(HabitFormPage), findsNothing);
    });

    testWidgets('a read error can be retried', (tester) async {
      stubGet(const Left<Failure, Habit>(DatabaseFailure()));
      await openForm(tester, habitId: 'h1');

      expect(find.text("Couldn't load your habits"), findsOneWidget);
      expect(
        find.text(
          'Something went wrong while reading your data. Please try again.',
        ),
        findsOneWidget,
      );
      expect(find.text('Try again'), findsOneWidget);

      stubGet(Right<Failure, Habit>(stored));
      await tester.tap(find.text('Try again'));
      await settle(tester);

      expect(nameField(tester).controller!.text, 'Read');
    });

    testWidgets('a read error in Arabic can be retried', (tester) async {
      stubGet(const Left<Failure, Habit>(DatabaseFailure()));
      await openForm(tester, habitId: 'h1', locale: const Locale('ar'));

      expect(find.text('تعذّر تحميل عاداتك'), findsOneWidget);
      expect(
        find.text('حدث خطأ أثناء قراءة بياناتك. حاول مرة أخرى.'),
        findsOneWidget,
      );
      expect(find.text('حاول مرة أخرى'), findsOneWidget);

      stubGet(Right<Failure, Habit>(stored));
      await tester.tap(find.text('حاول مرة أخرى'));
      await settle(tester);

      expect(nameField(tester).controller!.text, 'Read');
    });

    testWidgets('a read error fits a 360 wide phone in Arabic Dark x1.5', (
      tester,
    ) async {
      stubGet(const Left<Failure, Habit>(DatabaseFailure()));
      await openForm(
        tester,
        habitId: 'h1',
        locale: const Locale('ar'),
        brightness: Brightness.dark,
        textScale: 1.5,
        size: const Size(360, 800),
      );

      expect(find.text('تعذّر تحميل عاداتك'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a missing habit fits a 360 wide phone in English x1.5', (
      tester,
    ) async {
      stubGet(const Left<Failure, Habit>(NotFoundFailure()));
      await openForm(
        tester,
        habitId: 'h1',
        textScale: 1.5,
        size: const Size(360, 800),
      );

      expect(find.text('This habit is gone'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });

  group('fits a 360 wide phone without overflow', () {
    const phone = Size(360, 800);
    const variants = [
      (Locale('en'), Brightness.light, 1.0),
      (Locale('ar'), Brightness.dark, 1.5),
    ];

    /// The list is lazy: only what is scrolled into view gets laid out, so
    /// the test has to walk all the way down.
    Future<void> scrollToEnd(WidgetTester tester) async {
      for (var i = 0; i < 10; i++) {
        await tester.drag(find.byType(ListView), const Offset(0, -300));
        await tester.pump();
        expect(tester.takeException(), isNull);
      }
      await settle(tester);
    }

    for (final (locale, brightness, scale) in variants) {
      final label = '${locale.languageCode} ${brightness.name} x$scale';

      testWidgets('add mode with errors, $label', (tester) async {
        await openForm(
          tester,
          locale: locale,
          brightness: brightness,
          textScale: scale,
          size: phone,
        );
        expect(tester.takeException(), isNull);

        await tester.tap(find.byType(EvoloButton));
        await settle(tester);
        expect(tester.takeException(), isNull);

        await tester.enterText(find.byType(TextField), 'a' * 51);
        await settle(tester);
        expect(tester.takeException(), isNull);

        await scrollToEnd(tester);

        expect(find.byType(WeekdayPicker), findsOneWidget);
        expect(tester.takeException(), isNull);
      });

      testWidgets('edit mode with the schedule warning, $label', (
        tester,
      ) async {
        stubGet(
          Right<Failure, Habit>(
            stored.copyWith(name: 'اشرب كوب ماء كامل قبل كل وجبة طوال اليوم'),
          ),
        );
        await openForm(
          tester,
          habitId: 'h1',
          locale: locale,
          brightness: brightness,
          textScale: scale,
          size: phone,
        );
        expect(tester.takeException(), isNull);

        await scrollToEnd(tester);
        final sunday = find.byKey(const ValueKey('day-sunday'));
        await tester.ensureVisible(sunday);
        await tester.pump();
        await tester.tap(sunday);
        await settle(tester);
        await scrollToEnd(tester);

        expect(find.byIcon(Icons.info_outline), findsOneWidget);
        expect(find.byIcon(Icons.delete_outline), findsOneWidget);
        expect(tester.takeException(), isNull);
      });
    }
  });
}

/// What is under the form: only here so the form has a page to close to.
class _HomeStub extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => const Scaffold();
}

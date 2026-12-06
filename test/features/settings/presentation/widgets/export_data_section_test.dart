import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:evolo/features/settings/presentation/widgets/export_data_section.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';

import '../../../../helpers/mock_export_cubit.dart';
import '../../../../helpers/pump_app.dart';

void main() {
  setUpAll(initializeTestLocales);

  Future<MockExportCubit> pump(
    WidgetTester tester, {
    ExportStatus status = ExportStatus.idle,
    List<ExportStatus> then = const [],
    Locale locale = const Locale('en'),
    double textScale = 1,
  }) async {
    final cubit = mockExportCubit(status: status, then: then);
    await pumpApp(
      tester,
      locale: locale,
      textScale: textScale,
      home: Scaffold(
        body: SingleChildScrollView(
          child: BlocProvider<ExportCubit>.value(
            value: cubit,
            child: const ExportDataSection(),
          ),
        ),
      ),
    );
    // The stub's stream is a few events: a bounded wait, not pumpAndSettle.
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 100));
    return cubit;
  }

  testWidgets('says what is saved and has the button', (tester) async {
    await pump(tester);

    expect(
      find.textContaining('habits, check-ins and settings'),
      findsOneWidget,
    );
    expect(find.text('Export data'), findsOneWidget);
    expect(find.byType(CircularProgressIndicator), findsNothing);
  });

  testWidgets('the button asks the cubit to export', (tester) async {
    final cubit = await pump(tester);

    await tester.tap(find.text('Export data'));

    verify(cubit.export).called(1);
  });

  testWidgets('while it works: a spinner, and taps do nothing', (tester) async {
    final cubit = await pump(tester, status: ExportStatus.working);

    expect(find.byType(CircularProgressIndicator), findsOneWidget);
    await tester.tap(find.byType(FilledButton), warnIfMissed: false);

    verifyNever(cubit.export);
  });

  group('the message', () {
    testWidgets('saved', (tester) async {
      await pump(tester, then: [ExportStatus.working, ExportStatus.saved]);

      expect(find.text('Your data was exported'), findsOneWidget);
    });

    testWidgets('failed', (tester) async {
      await pump(tester, then: [ExportStatus.working, ExportStatus.failed]);

      expect(find.text("Couldn't export your data"), findsOneWidget);
    });

    testWidgets('closing the dialog shows nothing', (tester) async {
      await pump(tester, then: [ExportStatus.working, ExportStatus.idle]);

      expect(find.byType(SnackBar), findsNothing);
    });

    testWidgets('is in Arabic when the app is', (tester) async {
      await pump(
        tester,
        locale: const Locale('ar'),
        then: [ExportStatus.working, ExportStatus.saved],
      );

      expect(find.text('تم تصدير بياناتك'), findsOneWidget);
      expect(find.text('تصدير البيانات'), findsOneWidget);
    });
  });

  testWidgets('fits a 360 wide phone with big text, in Arabic too', (
    tester,
  ) async {
    for (final locale in [const Locale('en'), const Locale('ar')]) {
      await pump(tester, locale: locale, textScale: 1.5);

      expect(tester.takeException(), isNull, reason: locale.languageCode);
    }
  });
}

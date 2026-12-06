import 'package:bloc_test/bloc_test.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:mocktail/mocktail.dart';

class MockExportCubit extends MockCubit<ExportStatus> implements ExportCubit;

/// A stub that starts in [status], then goes through [then] (if any), and
/// whose `export()` does nothing. For pages that only show the button.
MockExportCubit mockExportCubit({
  ExportStatus status = ExportStatus.idle,
  Iterable<ExportStatus> then = const [],
}) {
  final cubit = MockExportCubit();
  whenListen(cubit, Stream.fromIterable(then), initialState: status);
  when(cubit.export).thenAnswer((_) async {});
  return cubit;
}

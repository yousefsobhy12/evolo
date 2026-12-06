import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/settings/domain/services/export_file_saver.dart';
import 'package:evolo/features/settings/domain/usecases/get_data_export.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:fpdart/fpdart.dart';

/// Where the "export data" button is.
enum ExportStatus {
  idle,

  /// Reading the data or waiting for the user to choose where to save it.
  working,

  /// The file was saved. The page shows a message when it sees this.
  saved,

  /// Reading or saving failed. The page shows a message when it sees this.
  failed,
}

/// The "export data" button of the profile page.
///
/// `saved` and `failed` are always reached through `working`, so the page can
/// listen for a *change* of status and show each message exactly once. A user
/// who closes the file dialog goes back to `idle`: that is a choice, not
/// news.
class ExportCubit extends Cubit<ExportStatus> {
  new(this._getDataExport, this._saver) : super(ExportStatus.idle);

  final GetDataExport _getDataExport;
  final ExportFileSaver _saver;

  Future<void> export() async {
    // A second tap while the dialog is open would open a second dialog.
    if (state == ExportStatus.working) return;
    emit(ExportStatus.working);

    final data = await _getDataExport();
    if (isClosed) return;
    final outcome = await data.fold<Future<Either<Failure, ExportSaveResult>>>(
      (failure) async => Left(failure),
      _saver.save,
    );
    if (isClosed) return;

    emit(
      outcome.fold(
        (_) => ExportStatus.failed,
        (result) => switch (result) {
          ExportSaveResult.saved => ExportStatus.saved,
          ExportSaveResult.cancelled => ExportStatus.idle,
        },
      ),
    );
  }
}

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:fpdart/fpdart.dart';

enum ExportSaveResult {
  saved,

  /// The user closed the file dialog. Not an error: nothing is shown.
  cancelled,
}

/// Puts an export where the user chooses. Never throws: every problem comes
/// back as a [Failure] inside `Left`.
abstract interface class ExportFileSaver {
  Future<Either<Failure, ExportSaveResult>> save(DataExport export);
}

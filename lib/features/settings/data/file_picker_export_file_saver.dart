import 'dart:convert';
import 'dart:typed_data';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/errors/guard.dart';
import 'package:evolo/core/utils/calendar_day.dart';
import 'package:evolo/features/settings/data/export_json_encoder.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:evolo/features/settings/domain/services/export_file_saver.dart';
import 'package:file_picker/file_picker.dart';
import 'package:fpdart/fpdart.dart';

class FilePickerExportFileSaver implements ExportFileSaver {
  new(this._encoder, {Future<Object?> Function(String, Uint8List)? pick})
    : _pick = pick ?? _showSaveDialog;

  final ExportJsonEncoder _encoder;
  final Future<Object?> Function(String fileName, Uint8List bytes) _pick;

  /// `evolo-export-2026-12-07.json`: the day (local) the export was made.
  static String fileNameFor(DateTime exportedAt) {
    final day = CalendarDay.fromDateTime(exportedAt).toIsoString();
    return 'evolo-export-$day.json';
  }

  @override
  Future<Either<Failure, ExportSaveResult>> save(DataExport export) {
    return guard(
      () async {
        final bytes = Uint8List.fromList(utf8.encode(_encoder.encode(export)));
        final location = await _pick(fileNameFor(export.exportedAt), bytes);
        return Right(
          location == null
              ? ExportSaveResult.cancelled
              : ExportSaveResult.saved,
        );
      },
      // Writing a file is not a database problem: a refusal from the system
      // (`PlatformException` is an `Exception`) is reported as unexpected.
      onException: (error) => UnexpectedFailure(cause: error),
    );
  }

  /// Not typed as a path or a Uri: the package changed that between versions,
  /// and all that matters here is "null means cancelled".
  static Future<Object?> _showSaveDialog(String fileName, Uint8List bytes) {
    return FilePicker.saveFile(fileName: fileName, bytes: bytes);
  }
}

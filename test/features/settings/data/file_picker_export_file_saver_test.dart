import 'dart:convert';
import 'dart:typed_data';

import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:evolo/features/settings/data/export_json_encoder.dart';
import 'package:evolo/features/settings/data/file_picker_export_file_saver.dart';
import 'package:evolo/features/settings/domain/entities/data_export.dart';
import 'package:evolo/features/settings/domain/services/export_file_saver.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:fpdart/fpdart.dart';

void main() {
  const encoder = ExportJsonEncoder();

  // Local noon: the same calendar day in every time zone.
  final exportedAt = DateTime(2026, 12, 7, 12);

  DataExport export({String? name}) => DataExport(
    exportedAt: exportedAt,
    habits: const [],
    completions: const [],
    preferences: UserPreferences(name: name),
  );

  late String? pickedName;
  late Uint8List? pickedBytes;

  FilePickerExportFileSaver saver(Future<Object?> Function() answer) {
    return FilePickerExportFileSaver(
      encoder,
      pick: (fileName, bytes) {
        pickedName = fileName;
        pickedBytes = bytes;
        return answer();
      },
    );
  }

  setUp(() {
    pickedName = null;
    pickedBytes = null;
  });

  group('file name', () {
    test('is the day of the export', () {
      expect(
        FilePickerExportFileSaver.fileNameFor(exportedAt),
        'evolo-export-2026-12-07.json',
      );
    });

    test('pads the month and the day', () {
      expect(
        FilePickerExportFileSaver.fileNameFor(DateTime(2026, 1, 5, 12)),
        'evolo-export-2026-01-05.json',
      );
    });
  });

  group('save', () {
    test('asks for the file with its name and the JSON as bytes', () async {
      final result = await saver(() async => 'file.json').save(export());

      expect(
        result,
        const Right<Failure, ExportSaveResult>(ExportSaveResult.saved),
      );
      expect(pickedName, 'evolo-export-2026-12-07.json');
      expect(utf8.decode(pickedBytes!), encoder.encode(export()));
    });

    test('the bytes are UTF-8, so Arabic names survive', () async {
      await saver(() async => 'file.json').save(export(name: 'يوسف'));

      final json =
          jsonDecode(utf8.decode(pickedBytes!)) as Map<String, Object?>;
      expect((json['profile']! as Map)['name'], 'يوسف');
    });

    test('whatever the dialog returns for a saved file is saved', () async {
      // Some versions of the package answer with a path, some with a Uri.
      for (final location in <Object>['/a/b.json', Uri.parse('content://x')]) {
        final result = await saver(() async => location).save(export());

        expect(
          result.toNullable(),
          ExportSaveResult.saved,
          reason: '$location',
        );
      }
    });

    test('closing the dialog is cancelled, not a failure', () async {
      final result = await saver(() async => null).save(export());

      expect(
        result,
        const Right<Failure, ExportSaveResult>(ExportSaveResult.cancelled),
      );
    });

    test('a refusal from the system is a failure, never thrown', () async {
      final error = Exception('no space left');

      final result = await saver(() async => throw error).save(export());

      expect(
        result,
        const Left<Failure, ExportSaveResult>(UnexpectedFailure()),
      );
      expect(result.getLeft().toNullable()!.cause, error);
    });

    test('so is anything else that goes wrong', () async {
      final result = await saver(() async => throw StateError('x'))
          .save(export());

      expect(result.getLeft().toNullable(), isA<UnexpectedFailure>());
    });
  });
}

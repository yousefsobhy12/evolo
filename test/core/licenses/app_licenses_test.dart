import 'dart:convert';

import 'package:evolo/core/licenses/app_licenses.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

/// Answers every asset with a text made from its path, so a test can tell
/// which file each entry was read from.
class _FakeBundle extends AssetBundle {
  final loaded = <String>[];

  @override
  Future<ByteData> load(String key) async {
    loaded.add(key);
    final bytes = Uint8List.fromList(utf8.encode('text of $key'));
    return ByteData.view(bytes.buffer);
  }
}

String _textOf(LicenseEntry entry) =>
    entry.paragraphs.map((paragraph) => paragraph.text).join('\n');

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(LicenseRegistry.reset);
  tearDown(LicenseRegistry.reset);

  test('lists both fonts and the avatars, each under its own name', () async {
    registerAppLicenses(bundle: _FakeBundle());

    final entries = await LicenseRegistry.licenses.toList();

    expect(entries.map((entry) => entry.packages.single), [
      'Outfit (font)',
      'Readex Pro (font)',
      'DiceBear Line Face (avatars)',
    ]);
  });

  test('each font gets the text of its own license file', () async {
    registerAppLicenses(bundle: _FakeBundle());

    final entries = await LicenseRegistry.licenses.toList();

    expect(_textOf(entries[0]), contains('text of $outfitLicenseAsset'));
    expect(_textOf(entries[1]), contains('text of $readexProLicenseAsset'));
  });

  test('nothing is read until the licenses are asked for', () async {
    final bundle = _FakeBundle();

    registerAppLicenses(bundle: bundle);

    expect(bundle.loaded, isEmpty);
    await LicenseRegistry.licenses.toList();
    expect(bundle.loaded, [outfitLicenseAsset, readexProLicenseAsset]);
  });

  test('the avatars entry says CC0 and where they are from', () async {
    registerAppLicenses(bundle: _FakeBundle());

    final entries = await LicenseRegistry.licenses.toList();
    final text = _textOf(entries.last);

    expect(text, contains('CC0 1.0'));
    expect(text, contains('DiceBear'));
  });

  // The two files are listed in pubspec.yaml. Without that, the app would
  // crash when the licenses page opens, and only on a device.
  test('the real license files are in the asset bundle', () async {
    registerAppLicenses();

    final entries = await LicenseRegistry.licenses.toList();

    expect(_textOf(entries[0]), contains('SIL Open Font License'));
    expect(_textOf(entries[0]), contains('Outfit'));
    expect(_textOf(entries[1]), contains('SIL Open Font License'));
    expect(_textOf(entries[1]), contains('Readex Pro'));
  });
}

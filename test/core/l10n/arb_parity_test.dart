import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

/// The ARB files are edited by hand, so nothing stops one language from
/// missing a key or a placeholder. This catches it before a user does.
void main() {
  Map<String, dynamic> readArb(String file) =>
      jsonDecode(File('lib/core/l10n/arb/$file').readAsStringSync())
          as Map<String, dynamic>;

  Set<String> messageKeys(Map<String, dynamic> arb) =>
      arb.keys.where((key) => !key.startsWith('@')).toSet();

  final en = readArb('app_en.arb');
  final ar = readArb('app_ar.arb');

  test('Arabic has exactly the same messages as English', () {
    expect(messageKeys(ar), messageKeys(en));
  });

  test('every English message has a description for translators', () {
    for (final key in messageKeys(en)) {
      final meta = en['@$key'] as Map<String, dynamic>?;
      expect(meta?['description'], isA<String>(), reason: key);
    }
  });

  test('every placeholder appears in both languages', () {
    for (final key in messageKeys(en)) {
      final meta = en['@$key'] as Map<String, dynamic>?;
      final placeholders = meta?['placeholders'] as Map<String, dynamic>?;
      if (placeholders == null) continue;

      for (final name in placeholders.keys) {
        expect(en[key], contains('{$name'), reason: 'en $key {$name}');
        expect(ar[key], contains('{$name'), reason: 'ar $key {$name}');
      }
    }
  });

  // A value pasted from the English file keeps the same keys and
  // placeholders, so the tests above cannot see it.
  test('Arabic messages are written in Arabic', () {
    // The same in both languages on purpose.
    const sameInBoth = {'appTitle'};
    final placeholder = RegExp(r'\{\w+\}');
    final latinLetter = RegExp('[A-Za-z]');
    final arabicLetter = RegExp(r'[\u0621-\u064A]');

    // Latin words and not one Arabic letter. A value such as
    // "{count}/{max}" has no words, so it passes.
    bool looksEnglish(String message) {
      final words = message.replaceAll(placeholder, '');
      return latinLetter.hasMatch(words) && !arabicLetter.hasMatch(words);
    }

    final notArabic = [
      for (final key in messageKeys(ar))
        if (!sameInBoth.contains(key) && looksEnglish(ar[key] as String)) key,
    ];

    expect(notArabic, isEmpty);
  });

  test('no message is empty', () {
    for (final arb in [en, ar]) {
      for (final key in messageKeys(arb)) {
        expect((arb[key] as String).trim(), isNotEmpty, reason: key);
      }
    }
  });
}

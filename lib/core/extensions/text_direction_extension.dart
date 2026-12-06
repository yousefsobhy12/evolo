import 'package:intl/intl.dart' as intl;
import 'package:material_ui/material_ui.dart';

final _firstLetter = RegExp(r'\p{L}', unicode: true);

/// The Unicode marks that open and close an isolated run of text. They have
/// no width and are not drawn.
const _firstStrongIsolate = '\u2068';
const _popDirectionalIsolate = '\u2069';

/// Text direction by the language of the text itself (first letter), for
/// user-typed content such as a habit name.
extension StringTextDirection on String {
  /// [TextDirection.rtl] or [TextDirection.ltr], or null when the text has no
  /// letters yet (empty, digits, punctuation, emoji): the caller then keeps
  /// the direction of the app.
  TextDirection? get detectedTextDirection {
    // Only the first letter is checked: `Bidi` treats emoji (surrogate
    // pairs) as left-to-right, so a name starting with one would be
    // misjudged if the whole text were passed.
    final letter = _firstLetter.stringMatch(this);
    if (letter == null) return null;
    if (intl.Bidi.startsWithRtl(letter)) return TextDirection.rtl;
    if (intl.Bidi.startsWithLtr(letter)) return TextDirection.ltr;
    return null;
  }

  /// This text as a run of its own inside a sentence: its direction no longer
  /// changes how the characters around it are placed. Use it for what the user
  /// typed when it goes inside a message of the app (a name in a greeting), so
  /// a Latin name in an Arabic sentence, or the reverse, does not move the
  /// punctuation next to it.
  String get isolated => '$_firstStrongIsolate$this$_popDirectionalIsolate';

  /// [detectedTextDirection], or [fallback] when the text is neutral.
  TextDirection textDirectionOr(TextDirection fallback) =>
      detectedTextDirection ?? fallback;
}

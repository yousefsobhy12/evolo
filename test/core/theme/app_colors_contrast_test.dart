import 'package:evolo/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../helpers/contrast_ratio.dart';

/// Contrast of the token pairs the Today screen relies on.
///
/// Until S6 these numbers were hand calculations; now a test computes them.
/// Text needs 4.5:1, icons and other UI components need 3:1.
void main() {
  <String, AppColors>{
    'light': AppColors.light,
    'dark': AppColors.dark,
  }.forEach((name, c) {
    group(name, () {
      test('"Set Now" (primaryDark) is readable and visible', () {
        expect(
          contrastRatio(c.onPrimaryDark, c.primaryDark),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.primaryDark, c.background),
          greaterThanOrEqualTo(3),
        );
      });

      test('card text is readable on the card surface', () {
        expect(
          contrastRatio(c.textPrimary, c.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.textSecondary, c.surface),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.textAccent, c.surface),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('the selected day (ink) is readable and visible', () {
        expect(contrastRatio(c.onInk, c.ink), greaterThanOrEqualTo(4.5));
        expect(contrastRatio(c.ink, c.background), greaterThanOrEqualTo(3));
      });

      test('the reminder card texts and its icon are readable', () {
        expect(
          contrastRatio(c.textPrimary, c.reminderCard),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.textSecondary, c.reminderCard),
          greaterThanOrEqualTo(4.5),
        );
        // The bell sits on a surface-colored circle inside the card.
        expect(contrastRatio(c.textAccent, c.surface), greaterThanOrEqualTo(3));
        expect(
          contrastRatio(c.primaryDark, c.reminderCard),
          greaterThanOrEqualTo(3),
        );
      });

      test('accent text is readable on the screen background', () {
        expect(
          contrastRatio(c.textAccent, c.background),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('the empty check circle is visible on the card surface', () {
        expect(contrastRatio(c.checkRing, c.surface), greaterThanOrEqualTo(3));
      });

      test('the number on each Pill bar is readable on that bar', () {
        expect(
          contrastRatio(c.onBarBrown, c.barBrown),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.onBarRust, c.barRust),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.onBarOlive, c.barOlive),
          greaterThanOrEqualTo(4.5),
        );
        expect(
          contrastRatio(c.onBarPink, c.barPink),
          greaterThanOrEqualTo(4.5),
        );
      });

      test('every Pill bar is visible on the surface', () {
        expect(contrastRatio(c.barBrown, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.barRust, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.barOlive, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.barPink, c.surface), greaterThanOrEqualTo(3));
      });

      test('the heatmap steps are distinct and the dark ones visible', () {
        // The empty square is white in Light and an elevated tone in
        // Dark, so its fill is deliberately close to the card; the
        // separation invariant is the 1px outline (and shadow) around
        // it, checked below. The filled steps still step apart.
        final steps = [c.heatEmpty, c.heatLow, c.heatMid, c.heatFull];
        for (var i = 0; i < steps.length - 1; i++) {
          expect(
            contrastRatio(steps[i], steps[i + 1]),
            greaterThanOrEqualTo(1.5),
          );
        }
        expect(contrastRatio(c.heatMid, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.heatFull, c.surface), greaterThanOrEqualTo(4.5));
        // The empty square's outline is what makes the grid visible.
        expect(contrastRatio(c.outline, c.surface), greaterThanOrEqualTo(3));
        // The snowflake and rest dot sit on the empty square.
        expect(
          contrastRatio(c.textPrimary, c.heatEmpty),
          greaterThanOrEqualTo(3),
        );
        expect(
          contrastRatio(c.textSecondary, c.heatEmpty),
          greaterThanOrEqualTo(3),
        );
      });

      test(
        'a number on the empty bar track (and its hatch lines) is readable',
        () {
          expect(
            contrastRatio(c.textPrimary, c.barTrack),
            greaterThanOrEqualTo(4.5),
          );
          expect(
            contrastRatio(c.textPrimary, c.barTrackStripe),
            greaterThanOrEqualTo(4.5),
          );
        },
      );

      test('outlines are visible on the surface and the background', () {
        expect(contrastRatio(c.outline, c.surface), greaterThanOrEqualTo(3));
        expect(contrastRatio(c.outline, c.background), greaterThanOrEqualTo(3));
      });
    });
  });
}

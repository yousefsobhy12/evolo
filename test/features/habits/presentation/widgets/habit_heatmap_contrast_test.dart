import 'package:evolo/core/theme/app_colors.dart';
import 'package:flutter_test/flutter_test.dart';

import '../../../../helpers/contrast_ratio.dart';

/// The heatmap sits on a surface-colored card.
void main() {
  <String, AppColors>{'light': AppColors.light, 'dark': AppColors.dark}.forEach(
    (name, c) {
      group(name, () {
        test('a completed day stands out from the card', () {
          expect(contrastRatio(c.heatFull, c.surface), greaterThanOrEqualTo(3));
        });

        // Not a WCAG threshold: it stops two steps from drifting together. The
        // empty square's fill is close to the card on purpose (white in
        // Light); its outline and shadow separate it, checked below.
        test('each step of the ramp is told apart from the one before', () {
          final ramp = [c.heatEmpty, c.heatLow, c.heatMid, c.heatFull];

          for (var i = 1; i < ramp.length; i++) {
            expect(
              contrastRatio(ramp[i], ramp[i - 1]),
              greaterThanOrEqualTo(1.25),
              reason: 'step $i',
            );
            expect(
              contrastRatio(ramp[i], c.surface),
              greaterThan(contrastRatio(ramp[i - 1], c.surface)),
              reason: 'step $i',
            );
          }
        });

        test('the snowflake, the rest dot and the outlines are visible', () {
          expect(
            contrastRatio(c.textPrimary, c.heatEmpty),
            greaterThanOrEqualTo(3),
          );
          expect(
            contrastRatio(c.textSecondary, c.heatEmpty),
            greaterThanOrEqualTo(3),
          );
          expect(contrastRatio(c.outline, c.surface), greaterThanOrEqualTo(3));
          expect(
            contrastRatio(c.textPrimary, c.surface),
            greaterThanOrEqualTo(3),
          );
        });
      });
    },
  );
}

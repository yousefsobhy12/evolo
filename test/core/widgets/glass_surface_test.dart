import 'package:evolo/core/theme/app_colors.dart';
import 'package:evolo/core/theme/app_radius.dart';
import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers/pump_app.dart';

void main() {
  /// The tint and rim decorations inside a GlassSurface.
  Iterable<BoxDecoration> glassDecorations(WidgetTester tester) {
    return tester
        .widgetList<DecoratedBox>(
          find.descendant(
            of: find.byType(GlassSurface),
            matching: find.byType(DecoratedBox),
          ),
        )
        .map((box) => box.decoration)
        .whereType<BoxDecoration>();
  }

  testWidgets('GlassSurface blurs the backdrop behind a translucent tint', (
    tester,
  ) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: Center(child: GlassSurface(child: Text('glass'))),
      ),
    );

    final surface = tester.widget<GlassSurface>(find.byType(GlassSurface));
    expect(
      surface.borderRadius,
      const BorderRadius.all(Radius.circular(AppRadius.glass)),
    );
    expect(surface.blurSigma, 16);
    expect(
      find.descendant(
        of: find.byType(GlassSurface),
        matching: find.byType(BackdropFilter),
      ),
      findsOneWidget,
    );
    expect(find.text('glass'), findsOneWidget);

    // The tint is the theme surface at 80%: readable, but the blurred
    // page still shows through.
    expect(
      glassDecorations(tester).any(
        (decoration) =>
            decoration.color == AppColors.light.surface.withValues(alpha: 0.8),
      ),
      isTrue,
    );
  });

  testWidgets('a custom tintAlpha washes the blur more lightly', (
    tester,
  ) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: Center(
          child: GlassSurface(
            tintAlpha: modalGlassTintAlpha,
            child: Text('glass'),
          ),
        ),
      ),
    );

    expect(modalGlassTintAlpha, 0.5);
    expect(
      glassDecorations(tester).any(
        (decoration) =>
            decoration.color ==
            AppColors.light.surface.withValues(alpha: modalGlassTintAlpha),
      ),
      isTrue,
    );
  });

  testWidgets('GlassSurface uses a white rim in Dark', (tester) async {
    await pumpApp(
      tester,
      brightness: Brightness.dark,
      home: const Scaffold(
        body: Center(child: GlassSurface(child: Text('glass'))),
      ),
    );

    expect(
      glassDecorations(tester).any((decoration) {
        final border = decoration.border;
        return border is Border &&
            border.top.color == Colors.white.withValues(alpha: 0.2);
      }),
      isTrue,
    );
  });

  testWidgets('GlassSurface uses a black rim in Light', (tester) async {
    await pumpApp(
      tester,
      home: const Scaffold(
        body: Center(child: GlassSurface(child: Text('glass'))),
      ),
    );

    expect(
      glassDecorations(tester).any((decoration) {
        final border = decoration.border;
        return border is Border &&
            border.top.color == Colors.black.withValues(alpha: 0.08);
      }),
      isTrue,
    );
  });
}

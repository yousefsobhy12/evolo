import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/digit_style.dart';
import 'package:evolo/core/l10n/digit_style_scope.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  /// Shows 12 with whatever `context.formatters` says. It is const, so only
  /// the scope can make it rebuild.
  const probe = _Probe();

  Widget app({DigitStyle? digitStyle, String language = 'ar'}) {
    return Directionality(
      textDirection: TextDirection.rtl,
      child: Localizations(
        locale: Locale(language),
        delegates: const [DefaultWidgetsLocalizations.delegate],
        child: digitStyle == null
            ? probe
            : DigitStyleScope(digitStyle: digitStyle, child: probe),
      ),
    );
  }

  testWidgets('is Latin without a scope', (tester) async {
    await tester.pumpWidget(app());
    await tester.pumpAndSettle();

    expect(find.text('12'), findsOneWidget);
  });

  testWidgets('changing the style rebuilds the readers', (tester) async {
    await tester.pumpWidget(app(digitStyle: DigitStyle.latin));
    await tester.pumpAndSettle();
    expect(find.text('12'), findsOneWidget);

    await tester.pumpWidget(app(digitStyle: DigitStyle.arabicIndic));
    await tester.pumpAndSettle();

    expect(find.text('١٢'), findsOneWidget);
  });
}

class _Probe extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) => Text(context.formatters.digits('12'));
}

import 'dart:ui';

import 'package:evolo/core/widgets/glass_surface.dart';
import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

/// A confirm dialog in the same frosted glass as the theme menu and the
/// sheets: the form behind shows blurred through it.
///
/// It keeps the stock `AlertDialog` layout — title, one scrollable content
/// block, actions at the end in an [OverflowBar] — and the same semantics
/// (the dialog scopes its route and names itself), only the panel is glass
/// instead of a solid surface. `showTimePicker` stays stock: a custom
/// picker is out of scope for S13.
class GlassDialog extends StatelessWidget {
  const new({
    required this.title,
    required this.content,
    required this.actions,
    super.key,
  });

  final Widget title;
  final Widget content;
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    final dialogTheme = Theme.of(context).dialogTheme;
    final textTheme = Theme.of(context).textTheme;
    // The same text styles the stock dialog uses.
    final titleStyle = dialogTheme.titleTextStyle ?? textTheme.headlineSmall;
    final contentStyle = dialogTheme.contentTextStyle ?? textTheme.bodyMedium;
    final actionsPadding =
        dialogTheme.actionsPadding ??
        const EdgeInsets.only(left: 24, right: 24, bottom: 24);

    Widget panel = GlassSurface(
      tintAlpha: modalGlassTintAlpha,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          // The title and the content scroll together; the actions stay put.
          Flexible(
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      24,
                      24,
                      0,
                    ),
                    child: DefaultTextStyle(
                      style: titleStyle!,
                      child: Semantics(container: true, child: title),
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsetsDirectional.fromSTEB(
                      24,
                      16,
                      24,
                      24,
                    ),
                    child: DefaultTextStyle(
                      style: contentStyle!,
                      child: Semantics(
                        container: true,
                        explicitChildNodes: true,
                        child: content,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          Padding(
            padding: actionsPadding,
            child: OverflowBar(
              alignment: MainAxisAlignment.end,
              spacing: 8,
              overflowAlignment: OverflowBarAlignment.end,
              overflowSpacing: 0,
              children: actions,
            ),
          ),
        ],
      ),
    );

    // The stock dialog names its route for screen readers (Android). iOS
    // leaves the title to do it.
    final label = switch (defaultTargetPlatform) {
      TargetPlatform.iOS || TargetPlatform.macOS => null,
      _ => MaterialLocalizations.of(context).alertDialogLabel,
    };
    if (label != null) {
      panel = Semantics(
        scopesRoute: true,
        explicitChildNodes: true,
        namesRoute: true,
        label: label,
        child: panel,
      );
    }

    return Dialog(
      backgroundColor: Colors.transparent,
      elevation: 0,
      semanticsRole: SemanticsRole.alertDialog,
      child: panel,
    );
  }
}

/// Opens a [GlassDialog] over the light modal barrier, so the page behind
/// the glass stays visible instead of greyed out by the stock barrier.
Future<T?> showGlassDialog<T>(
  BuildContext context, {
  required WidgetBuilder builder,
}) {
  return showDialog<T>(
    context: context,
    barrierColor: modalGlassBarrierColor,
    builder: builder,
  );
}

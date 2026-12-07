import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/widgets/state_message.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// Shown for an unknown route (the router's `errorBuilder`).
///
/// Built on the shared [StateMessage] so it scrolls instead of overflowing
/// at a large system font, stays within the content width on wide screens,
/// and looks like every other Empty/Error state in the app.
class RouteErrorPage extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return Scaffold(
      body: StateMessage(
        icon: Icons.error_outline,
        iconColor: context.colorScheme.error,
        title: l10n.pageNotFoundTitle,
        message: l10n.pageNotFoundMessage,
        action: FilledButton(
          onPressed: () => context.go(AppRoutes.today),
          child: Text(l10n.goHome),
        ),
      ),
    );
  }
}

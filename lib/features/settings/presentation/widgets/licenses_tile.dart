import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:material_ui/material_ui.dart';

/// The row that opens the licenses page: Flutter's own `LicensePage`, which
/// lists the packages' licenses and the ones added by `registerAppLicenses`.
///
/// The page opens on the root navigator, so it covers the bottom bar like the
/// habit form does. It is Flutter's page, so its texts come from
/// `MaterialLocalizations`, in the language of the app.
class LicensesTile extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return ListTile(
      // The section around it already sets the side margins.
      contentPadding: EdgeInsets.zero,
      leading: const Icon(Icons.description_outlined),
      title: Text(l10n.licensesTitle),
      subtitle: Text(l10n.licensesSubtitle),
      // "Opens a page". The icon mirrors by itself in Arabic.
      trailing: ExcludeSemantics(
        child: Icon(
          Icons.chevron_right,
          size: 20,
          color: context.colors.textSecondary,
        ),
      ),
      onTap: () => showLicensePage(
        context: context,
        applicationName: l10n.appTitle,
        useRootNavigator: true,
      ),
    );
  }
}

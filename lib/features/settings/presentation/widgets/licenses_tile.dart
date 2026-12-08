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

    final colors = context.colors;

    return ListTile(
      // The card around it already sets the side margins.
      contentPadding: const EdgeInsets.symmetric(vertical: 4),
      // The same soft orange tile as the preference rows above it.
      leading: Container(
        width: 36,
        height: 36,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: colors.tileOrange,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Icon(Icons.info_outline, size: 20, color: colors.onTileOrange),
      ),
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

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// The font licenses, bundled as assets (declared in `pubspec.yaml`).
const outfitLicenseAsset = 'assets/fonts/licenses/Outfit/OFL.txt';
const readexProLicenseAsset = 'assets/fonts/licenses/ReadexPro/OFL.txt';

/// The avatars are CC0 (public domain), which asks for no credit. They are
/// listed anyway, so the licenses page says where every bundled file is from.
const avatarsLicenseText =
    'The profile avatars are drawn from the "Line Face" style of DiceBear '
    '(https://www.dicebear.com/styles/lines/).\n\n'
    'The style is released under the CC0 1.0 Universal public domain '
    'dedication (https://creativecommons.org/publicdomain/zero/1.0/). '
    'No attribution is required; it is credited here as a courtesy.';

/// Adds the licenses of what Evolo bundles to Flutter's [LicenseRegistry], so
/// the licenses page lists them next to the packages' own.
///
/// Flutter collects the licenses of the packages by itself, but not those of
/// fonts and images that live in `assets/`. The SIL Open Font License asks for
/// its text to travel with the font, which is why the fonts are here.
///
/// Call it once, before the licenses page can open (`main` does): a second
/// call lists everything twice. The files are read when the page asks, not
/// here, so this costs nothing at start-up.
void registerAppLicenses({AssetBundle? bundle}) {
  LicenseRegistry.addLicense(() => _collect(bundle ?? rootBundle));
}

Stream<LicenseEntry> _collect(AssetBundle bundle) async* {
  yield LicenseEntryWithLineBreaks(const [
    'Outfit (font)',
  ], await bundle.loadString(outfitLicenseAsset));
  yield LicenseEntryWithLineBreaks(const [
    'Readex Pro (font)',
  ], await bundle.loadString(readexProLicenseAsset));
  yield const LicenseEntryWithLineBreaks([
    'DiceBear Line Face (avatars)',
  ], avatarsLicenseText);
}

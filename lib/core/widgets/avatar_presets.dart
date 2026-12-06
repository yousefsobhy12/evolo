/// The avatars the user can pick, kept in `assets/avatars/`.
///
/// "Line Face" by DiceBear, licensed under CC0 1.0
/// (https://creativecommons.org/publicdomain/zero/1.0/). The files are the
/// generated SVGs with their shapes written out in place (no `<use>` or
/// clip), so every SVG renderer draws them the same.
///
/// The choice is stored as a text key (`preset:01`) so that another kind of
/// key (a picture from the phone) can be added later without a migration.
abstract final class AvatarPresets {
  static const String _prefix = 'preset:';

  /// The keys that can be picked, in the order they are shown.
  static const List<String> keys = [
    'preset:01',
    'preset:02',
    'preset:03',
    'preset:04',
    'preset:05',
    'preset:06',
    'preset:07',
    'preset:08',
    'preset:09',
    'preset:10',
    'preset:11',
    'preset:12',
  ];

  /// The asset of [key], or null when [key] is null or is not one of ours (a
  /// value from a newer version of the app, say).
  static String? assetOf(String? key) {
    if (key == null || !keys.contains(key)) return null;
    return 'assets/avatars/avatar_${key.substring(_prefix.length)}.svg';
  }
}

import 'package:evolo/core/extensions/extensions.dart';
import 'package:material_ui/material_ui.dart';

/// The "pick one" control of the app: a full-width pill split into one
/// segment per option.
///
/// A `SegmentedButton`, so the selected state, focus and the "one of many"
/// announcement for screen readers come from Material. Only the colors are
/// ours: the selected segment uses `ink`, the same as the selected day on
/// Today.
///
/// With [lightChips] the same choice is drawn as light chips on a muted
/// track instead — the selected chip is a quiet white (light) or raised
/// (dark) pill. The profile page uses it inside its grouped cards, where
/// the heavy ink segments repeated down the page. Each chip announces
/// itself as a selected-or-not button.
class PillSegmentedButton<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.selected,
    required this.onChanged,
    this.lightChips = false,
    super.key,
  });

  /// Each value with its label, drawn in this order from the start side.
  final Map<T, String> options;

  final T selected;
  final ValueChanged<T> onChanged;

  /// Light chips on a muted track instead of the ink segments.
  final bool lightChips;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

    if (lightChips) {
      final dark = Theme.of(context).brightness == Brightness.dark;
      return Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          // On the white card the track is the muted beige; on the dark
          // card it sinks to the page background so the raised selected
          // chip still reads as the light one.
          color: dark ? colors.background : colors.surfaceMuted,
          borderRadius: BorderRadius.circular(999),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            for (final MapEntry(:key, :value) in options.entries)
              Semantics(
                container: true,
                button: true,
                selected: key == selected,
                label: value,
                excludeSemantics: true,
                onTap: () => onChanged(key),
                child: Material(
                  color: key == selected
                      ? (dark ? colors.surfaceMuted : colors.surface)
                      : Colors.transparent,
                  borderRadius: BorderRadius.circular(999),
                  clipBehavior: Clip.antiAlias,
                  child: InkWell(
                    onTap: () => onChanged(key),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 8,
                      ),
                      child: Text(
                        value,
                        style: context.textTheme.bodyMedium?.copyWith(
                          fontSize: 14,
                          fontWeight: key == selected
                              ? FontWeight.w600
                              : FontWeight.w400,
                          color: key == selected
                              ? colors.textPrimary
                              : colors.textSecondary,
                        ),
                      ),
                    ),
                  ),
                ),
              ),
          ],
        ),
      );
    }

    return SegmentedButton<T>(
      // The segments share the full width.
      expandedInsets: EdgeInsets.zero,
      showSelectedIcon: false,
      segments: [
        for (final MapEntry(:key, :value) in options.entries)
          ButtonSegment<T>(value: key, label: Text(value)),
      ],
      selected: {selected},
      onSelectionChanged: (selection) => onChanged(selection.first),
      style: SegmentedButton.styleFrom(
        backgroundColor: colors.surface,
        foregroundColor: colors.textPrimary,
        selectedBackgroundColor: colors.ink,
        selectedForegroundColor: colors.onInk,
        side: BorderSide.none,
        shape: const StadiumBorder(),
      ),
    );
  }
}

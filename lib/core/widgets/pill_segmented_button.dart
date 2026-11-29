import 'package:evolo/core/extensions/extensions.dart';
import 'package:material_ui/material_ui.dart';

/// The "pick one" control of the app: a full-width pill split into one
/// segment per option.
///
/// A `SegmentedButton`, so the selected state, focus and the "one of many"
/// announcement for screen readers come from Material. Only the colors are
/// ours: the selected segment uses `ink`, the same as the selected day on
/// Today.
class PillSegmentedButton<T> extends StatelessWidget {
  const new({
    required this.options,
    required this.selected,
    required this.onChanged,
    super.key,
  });

  /// Each value with its label, drawn in this order from the start side.
  final Map<T, String> options;

  final T selected;
  final ValueChanged<T> onChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;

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

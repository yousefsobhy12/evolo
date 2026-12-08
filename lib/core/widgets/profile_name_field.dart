import 'package:evolo/core/errors/failure.dart';
import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/app_formatters.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/domain/entities/user_preferences.dart';
import 'package:material_ui/material_ui.dart';

/// The optional name. Each change is saved at once (at most 30 characters
/// into a local database), so nothing typed is lost if the app is closed
/// while the field still has focus.
///
/// The field owns its text. The cubit keeps the trimmed name, and putting that
/// back into the field would move the caret and eat the space the user types
/// between two words, so the saved name is only read for the first value.
///
/// Shared by the profile page and the onboarding name-and-avatar variant.
class ProfileNameField extends StatefulWidget {
  const new({
    required this.initialName,
    required this.onChanged,
    this.headerStyle = false,
    super.key,
  });

  final String initialName;
  final ValueChanged<String> onChanged;

  /// The profile header form: the name large and centered under the avatar,
  /// with no field fill and the counter in a caption under it. The
  /// onboarding variant keeps the filled field.
  final bool headerStyle;

  @override
  State<ProfileNameField> createState() => _ProfileNameFieldState();
}

class _ProfileNameFieldState extends State<ProfileNameField> {
  late final TextEditingController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.initialName);
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.colors;
    final text = _controller.text;
    // The text is not state of the cubit (only the saved name is), so the
    // rule is asked here. It is the same rule the repository enforces.
    final tooLong =
        UserPreferences.validateName(text) == ValidationReason.nameTooLong;

    // The counter is app text, so it follows the digit choice. The name
    // itself never goes through `digits()`.
    final counter = context.formatters.digits(
      l10n.profileNameCounter(
        UserPreferences.nameLength(text),
        UserPreferences.maxNameLength,
      ),
    );
    final counterStyle = context.textTheme.bodySmall?.copyWith(
      color: tooLong ? colors.error : colors.textSecondary,
    );

    // The visible title sits above the field, so the field gets its name for
    // screen readers here.
    final field = Semantics(
      label: l10n.profileName,
      child: TextField(
        controller: _controller,
        textInputAction: TextInputAction.done,
        textCapitalization: TextCapitalization.words,
        keyboardType: TextInputType.name,
        textAlign: widget.headerStyle ? TextAlign.center : TextAlign.start,
        style: widget.headerStyle ? context.textTheme.headlineMedium : null,
        // By the language of what is typed (null while it has no letters yet:
        // then the app's own direction applies).
        textDirection: text.detectedTextDirection,
        // A tap anywhere else, the bottom bar included, closes the keyboard.
        onTapOutside: (_) => FocusManager.instance.primaryFocus?.unfocus(),
        onChanged: (value) {
          setState(() {});
          widget.onChanged(value);
        },
        decoration: InputDecoration(
          hintText: l10n.profileNameHint,
          errorText: tooLong
              ? context.formatters.digits(
                  l10n.profileNameTooLongError(UserPreferences.maxNameLength),
                )
              : null,
          // In the header the caption under the field carries the counter,
          // centered with the name.
          counter: widget.headerStyle
              ? const SizedBox.shrink()
              : Text(counter, style: counterStyle),
          filled: widget.headerStyle ? false : null,
          isDense: widget.headerStyle,
          contentPadding: widget.headerStyle
              ? const EdgeInsets.symmetric(vertical: 4)
              : null,
          border: widget.headerStyle ? InputBorder.none : null,
          enabledBorder: widget.headerStyle ? InputBorder.none : null,
          focusedBorder: widget.headerStyle ? InputBorder.none : null,
          errorBorder: widget.headerStyle ? InputBorder.none : null,
          focusedErrorBorder: widget.headerStyle ? InputBorder.none : null,
        ),
      ),
    );

    if (!widget.headerStyle) return field;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        field,
        Text(
          '${l10n.profileName} · $counter',
          style: counterStyle,
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}

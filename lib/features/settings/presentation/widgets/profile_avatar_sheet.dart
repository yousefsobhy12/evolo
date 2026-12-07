import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_picker.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// Opens the avatar choices in a bottom sheet.
///
/// A choice is saved at once and the profile behind shows it, so there is
/// nothing to confirm or cancel: "Done" only closes. Same as the sheet of the
/// habit form.
Future<void> showProfileAvatarSheet(BuildContext context) {
  // The sheet is a separate route, so the cubit is handed over by value.
  final cubit = context.read<PreferencesCubit>();

  return showModalBottomSheet<void>(
    context: context,
    // Lets the sheet be taller than half the screen with big text.
    isScrollControlled: true,
    useSafeArea: true,
    showDragHandle: true,
    backgroundColor: context.colors.background,
    builder: (_) => BlocProvider<PreferencesCubit>.value(
      value: cubit,
      child: const _AvatarSheet(),
    ),
  );
}

class _AvatarSheet extends StatelessWidget {
  const new();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final cubit = context.read<PreferencesCubit>();

    return BlocBuilder<PreferencesCubit, PreferencesState>(
      builder: (context, state) => SafeArea(
        top: false,
        child: Column(
          // As tall as the content, up to the screen.
          mainAxisSize: MainAxisSize.min,
          children: [
            SingleChildScrollView(
              padding: const EdgeInsetsDirectional.symmetric(
                horizontal: AppSpacing.screen,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Semantics(
                    header: true,
                    child: Text(
                      l10n.profileAvatar,
                      style: context.textTheme.titleMedium,
                    ),
                  ).paddingDirectional(bottom: AppSpacing.s12),
                  ProfileAvatarPicker(
                    selectedKey: state.preferences.avatarKey,
                    onSelected: cubit.setAvatarKey,
                  ),
                ],
              ),
            ).flexible(),
            // Outside the scroll, so it is always reachable.
            Padding(
              padding: const EdgeInsetsDirectional.all(AppSpacing.screen),
              child: FilledButton(
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l10n.done),
              ).fullWidth(),
            ),
          ],
        ),
      ),
    );
  }
}

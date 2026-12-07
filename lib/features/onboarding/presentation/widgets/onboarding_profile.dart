import 'dart:async';

import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/profile_name_field.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_header.dart';
import 'package:evolo/features/settings/presentation/widgets/profile_avatar_sheet.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// The last onboarding page, variant B: the user can add a name and pick an
/// avatar. Both are optional and save as they are picked, like on the
/// profile page, so skipping them keeps no name and no avatar. The title
/// and body below say so.
class OnboardingProfileContent extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final state = context.watch<PreferencesCubit>().state;
    final preferences = context.read<PreferencesCubit>();

    return Column(
      children: [
        AppSpacing.s24.vSpace,
        ProfileAvatarHeader(
          avatarKey: state.preferences.avatarKey,
          onEdit: () => unawaited(showProfileAvatarSheet(context)),
        ),
        AppSpacing.s16.vSpace,
        Semantics(
          header: true,
          child: Text(l10n.profileName, style: context.textTheme.titleMedium),
        ),
        AppSpacing.s12.vSpace,
        ProfileNameField(
          initialName: state.preferences.name ?? '',
          onChanged: preferences.setName,
        ),
        AppSpacing.s32.vSpace,
        Semantics(
          header: true,
          child: Text(
            l10n.onboardingProfileTitle,
            style: context.textTheme.headlineLarge,
            textAlign: TextAlign.center,
          ),
        ),
        AppSpacing.s16.vSpace,
        Text(
          l10n.onboardingProfileBody,
          style: context.textTheme.bodyLarge?.copyWith(
            color: context.colors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        AppSpacing.s24.vSpace,
      ],
    );
  }
}

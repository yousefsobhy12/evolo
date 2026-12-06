import 'package:evolo/core/extensions/extensions.dart';
import 'package:evolo/core/l10n/l10n.dart';
import 'package:evolo/core/theme/app_spacing.dart';
import 'package:evolo/core/widgets/evolo_button.dart';
import 'package:evolo/features/settings/presentation/cubit/export_cubit.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';

/// What "export data" does, and the button. Needs an [ExportCubit] above it.
///
/// The result is a SnackBar: the file dialog is the system's, so the page
/// itself has nothing else to show. Closing the dialog shows nothing.
class ExportDataSection extends StatelessWidget {
  const new({super.key});

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;

    return BlocConsumer<ExportCubit, ExportStatus>(
      listenWhen: (previous, current) =>
          previous != current &&
          (current == ExportStatus.saved || current == ExportStatus.failed),
      listener: (context, status) {
        final message = status == ExportStatus.saved
            ? l10n.exportDataSaved
            : l10n.exportDataFailed;
        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(SnackBar(content: Text(message)));
      },
      builder: (context, status) {
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              l10n.exportDataHint,
              style: context.textTheme.bodyMedium?.copyWith(
                color: context.colors.textSecondary,
              ),
            ),
            AppSpacing.s16.vSpace,
            EvoloButton(
              label: l10n.exportData,
              icon: Icons.file_download_outlined,
              isLoading: status == ExportStatus.working,
              loadingLabel: l10n.exportDataWorking,
              onPressed: context.read<ExportCubit>().export,
            ),
          ],
        );
      },
    );
  }
}

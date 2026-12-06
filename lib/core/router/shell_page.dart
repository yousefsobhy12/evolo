import 'dart:async';

import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_state.dart';
import 'package:evolo/core/router/app_routes.dart';
import 'package:evolo/core/widgets/app_nav_bar.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

/// The frame around the tabs: the open tab above, the bottom bar under it.
///
/// Pages that must hide the bar (the habit form) are routes outside the
/// shell.
class ShellPage extends StatelessWidget {
  const new({required this.navigationShell, super.key});

  /// The tabs, one `Navigator` each. Its branches follow the order of
  /// [AppNavTab].
  final StatefulNavigationShell navigationShell;

  @override
  Widget build(BuildContext context) {
    final currentTab = AppNavTab.values[navigationShell.currentIndex];

    // The Android back button: from another tab it returns to Home, and from
    // Home it leaves the app.
    return PopScope(
      canPop: currentTab == AppNavTab.home,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) navigationShell.goBranch(AppNavTab.home.index);
      },
      child: Scaffold(
        // The pages scroll behind the floating bar. The Scaffold reports its
        // height to them as `MediaQuery.paddingOf(context).bottom`, and each
        // page leaves that much room under its last item.
        extendBody: true,
        body: navigationShell,
        // SnackBars still show above a bar in this slot.
        // The preferences cubit lives above the whole app.
        bottomNavigationBar:
            BlocSelector<PreferencesCubit, PreferencesState, String?>(
              selector: (state) => state.preferences.avatarKey,
              builder: (context, avatarKey) => AppNavBar(
                currentTab: currentTab,
                avatarKey: avatarKey,
                onTabSelected: (tab) => navigationShell.goBranch(
                  tab.index,
                  // Tapping the open tab goes back to its first page.
                  initialLocation: tab == currentTab,
                ),
                onAddPressed: () => unawaited(context.push(AppRoutes.newHabit)),
              ),
            ),
      ),
    );
  }
}

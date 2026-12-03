import 'package:evolo/core/router/app_routes.dart';
import 'package:go_router/go_router.dart';

/// Whether a tap on a notification may take the user to Today from [path].
///
/// Not while a habit form is open: the user could be half way through typing
/// a name, and a reminder arriving must not throw that away.
bool shouldOpenToday(String path) {
  if (path == AppRoutes.newHabit) return false;
  final segments = Uri.parse(path).pathSegments;
  final isEditForm =
      segments.length == 3 && segments[0] == 'habits' && segments[2] == 'edit';
  return !isEditForm;
}

/// What a tap on a reminder does while the app is alive: shows Today, the
/// screen where the habit can be checked off. `go` (not `push`) so the user
/// does not end up with Today stacked on top of whatever was open.
void openTodayFromNotification(GoRouter router) {
  // Not `uri.path`: go_router leaves pushed screens (the forms are pushed)
  // out of `uri`, so with a form open it would still say "/". The last match
  // is the screen on top, pushed or not.
  final path = router.routerDelegate.currentConfiguration.last.matchedLocation;
  if (shouldOpenToday(path)) router.go(AppRoutes.today);
}

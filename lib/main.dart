import 'package:evolo/app.dart';
import 'package:evolo/core/database/app_database.dart';
import 'package:evolo/core/di/injection.dart';
import 'package:evolo/core/licenses/app_licenses.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
import 'package:evolo/dev/debug_flags.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/date_symbol_data_local.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  // The fonts' and avatars' licenses, for the licenses page.
  registerAppLicenses();
  // Needed by DateFormat in AppFormatters (month names per language).
  await Future.wait([
    initializeDateFormatting('ar'),
    initializeDateFormatting('en'),
  ]);
  await configureDependencies();
  // Debug only, and a no-op in release (restore returns at once there):
  // the slow-loading toggle survives restarts, so the first screen
  // (Today) already waits when it was left on.
  await DebugFlags.restore(getIt<AppDatabase>());
  await getIt<PreferencesCubit>().load();
  runApp(const EvoloApp());
}

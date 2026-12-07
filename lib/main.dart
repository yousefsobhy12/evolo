import 'package:evolo/app.dart';
import 'package:evolo/core/di/injection.dart';
import 'package:evolo/core/licenses/app_licenses.dart';
import 'package:evolo/core/preferences/presentation/cubit/preferences_cubit.dart';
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
  await getIt<PreferencesCubit>().load();
  runApp(const EvoloApp());
}

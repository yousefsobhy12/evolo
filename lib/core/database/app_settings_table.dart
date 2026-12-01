import 'package:drift/drift.dart';

/// App-wide settings as text pairs, so a new setting needs no migration.
/// Since schema version 3. The reminder card's dismissal is its first user,
/// and the Settings screen (S11) can add its own keys.
@DataClassName('AppSettingRow')
class AppSettings extends Table {
  TextColumn get settingKey => text()();
  TextColumn get settingValue => text()();

  @override
  Set<Column<Object>> get primaryKey => {settingKey};
}

import 'package:equatable/equatable.dart';

/// What the user currently allows the app to do with notifications. Read from
/// the system each time, because the user can change it in settings at any
/// moment.
final class NotificationStatus extends Equatable {
  const new({
    required this.notificationsAllowed,
    required this.exactAlarmsAllowed,
  });

  /// False when notifications are off for the app: reminders are still handed
  /// to the system, but nothing shows until this becomes true.
  final bool notificationsAllowed;

  /// False when reminders may arrive a few minutes late.
  final bool exactAlarmsAllowed;

  @override
  List<Object> get props => [notificationsAllowed, exactAlarmsAllowed];
}

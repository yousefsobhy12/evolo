import 'package:equatable/equatable.dart';

/// What the system accepted after scheduling a plan.
final class ScheduleReport extends Equatable {
  const new({required this.scheduledCount, required this.isExact});

  /// Reminders handed to the system, the refresh notification included.
  final int scheduledCount;

  /// False when exact alarms are not allowed, so reminders may arrive late.
  final bool isExact;

  @override
  List<Object> get props => [scheduledCount, isExact];
}

/// The one thing the reminder card on Today has to say, if anything.
enum ReminderPrompt {
  none,

  /// Habits remind, but notifications are off: nothing will show.
  notificationsOff,

  /// Habits remind, but exact alarms are off: reminders may be late.
  inexact,

  /// There are habits and none of them reminds.
  setUp,
}

import '../models/liability.dart';
import '../models/task.dart';

/// Days-before-due that EMI reminders fire (soonest last).
const List<int> kLiabilityReminderOffsets = <int>[7, 3, 1];

/// Provider-agnostic contract for scheduling on-device reminders.
///
/// The default [NoopNotificationService] does nothing (used in tests, on the
/// web, and before initialization). [LocalNotificationService] implements real
/// scheduled notifications via flutter_local_notifications.
abstract interface class NotificationService {
  /// Prepares the platform plugin and timezone data. Safe to call once.
  Future<void> init();

  /// Requests OS notification permission. Returns true if granted (or n/a).
  Future<bool> requestPermission();

  /// Schedules (or reschedules) the reminder for [task]. No-op if the task has
  /// no reminder, is complete, or the fire time is in the past.
  Future<void> scheduleReminder(Task task);

  /// Cancels any pending reminder for the given task id.
  Future<void> cancelReminder(String taskId);

  /// Schedules (or reschedules) EMI due-date reminders for [liability] at
  /// [kLiabilityReminderOffsets] days before the next due date. Past offsets
  /// are skipped.
  Future<void> scheduleLiabilityReminders(Liability liability);

  /// Cancels every pending EMI reminder for the given liability id.
  Future<void> cancelLiabilityReminders(String liabilityId);

  /// Cancels every pending reminder.
  Future<void> cancelAll();
}

/// A no-op implementation. Lets the rest of the app run without the plugin.
class NoopNotificationService implements NotificationService {
  const NoopNotificationService();

  @override
  Future<void> init() async {}

  @override
  Future<bool> requestPermission() async => true;

  @override
  Future<void> scheduleReminder(Task task) async {}

  @override
  Future<void> cancelReminder(String taskId) async {}

  @override
  Future<void> scheduleLiabilityReminders(Liability liability) async {}

  @override
  Future<void> cancelLiabilityReminders(String liabilityId) async {}

  @override
  Future<void> cancelAll() async {}
}

/// Stable 31-bit notification id derived from a task id (Android requires int
/// ids). Kept out of the implementation so it can be unit-tested.
int notificationIdFor(String taskId) => taskId.hashCode & 0x7fffffff;

/// Stable 31-bit id for a task's "time is up" full-screen alarm — a distinct
/// namespace from the pre-due reminder so both can be scheduled per task.
int alarmNotificationIdFor(String taskId) =>
    'alarm#$taskId'.hashCode & 0x7fffffff;

/// Stable 31-bit notification id for a liability's EMI reminder at a given
/// days-before offset. The `emi#` namespace + offset keep the three reminders
/// per liability distinct from each other and from task ids.
int liabilityNotificationId(String liabilityId, int daysBefore) =>
    'emi#$liabilityId#$daysBefore'.hashCode & 0x7fffffff;

import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/models/liability.dart';
import 'package:t_manager/models/task.dart';
import 'package:t_manager/services/notification_service.dart';

Task _task({
  required TaskReminder reminder,
  required DateTime due,
  bool done = false,
}) =>
    Task(
      id: 'r',
      title: 'Reminder task',
      category: TaskCategory.work,
      priority: TaskPriority.medium,
      dueAt: due,
      reminder: reminder,
      isDone: done,
    );

void main() {
  group('TaskReminder', () {
    final DateTime due = DateTime(2030, 1, 1, 9, 0);

    test('lead times compute the correct fire time', () {
      expect(TaskReminder.onTime.fireTimeFor(due), due);
      expect(TaskReminder.min15.fireTimeFor(due),
          due.subtract(const Duration(minutes: 15)));
      expect(TaskReminder.hour1.fireTimeFor(due),
          due.subtract(const Duration(hours: 1)));
      expect(TaskReminder.day1.fireTimeFor(due),
          due.subtract(const Duration(days: 1)));
    });

    test('none disables the reminder', () {
      expect(TaskReminder.none.isEnabled, isFalse);
      expect(TaskReminder.none.fireTimeFor(due), isNull);
    });

    test('byName round-trips and falls back to none', () {
      expect(TaskReminder.byName('min30'), TaskReminder.min30);
      expect(TaskReminder.byName('bogus'), TaskReminder.none);
      expect(TaskReminder.byName(null), TaskReminder.none);
    });
  });

  group('Task.reminderAt', () {
    test('is null when complete', () {
      final Task t = _task(
        reminder: TaskReminder.min15,
        due: DateTime(2030, 1, 1, 9, 0),
        done: true,
      );
      expect(t.reminderAt, isNull);
    });

    test('reflects the chosen lead time when open', () {
      final DateTime due = DateTime(2030, 1, 1, 9, 0);
      final Task t = _task(reminder: TaskReminder.min30, due: due);
      expect(t.reminderAt, due.subtract(const Duration(minutes: 30)));
    });
  });

  test('notificationIdFor is stable and non-negative', () {
    expect(notificationIdFor('abc'), notificationIdFor('abc'));
    expect(notificationIdFor('abc'), isNonNegative);
    expect(notificationIdFor('abc') == notificationIdFor('xyz'), isFalse);
  });

  group('liabilityNotificationId', () {
    test('is stable, non-negative and distinct per offset', () {
      expect(liabilityNotificationId('loan', 7),
          liabilityNotificationId('loan', 7));
      expect(liabilityNotificationId('loan', 7), isNonNegative);
      expect(
          liabilityNotificationId('loan', 7) ==
              liabilityNotificationId('loan', 3),
          isFalse);
    });

    test('differs from a task id with the same string', () {
      expect(liabilityNotificationId('loan', 1) == notificationIdFor('loan'),
          isFalse);
    });

    test('has a reminder id for every configured offset', () {
      expect(kLiabilityReminderOffsets, isNotEmpty);
      final Set<int> ids = kLiabilityReminderOffsets
          .map((int d) => liabilityNotificationId('loan', d))
          .toSet();
      expect(ids.length, kLiabilityReminderOffsets.length);
    });
  });

  testWidgets('NoopNotificationService never throws', (WidgetTester tester) async {
    const NotificationService svc = NoopNotificationService();
    await svc.init();
    expect(await svc.requestPermission(), isTrue);
    await svc.scheduleReminder(_task(
      reminder: TaskReminder.min15,
      due: DateTime(2030, 1, 1, 9, 0),
    ));
    await svc.cancelReminder('r');
    await svc.scheduleLiabilityReminders(const Liability(
      id: 'l1',
      name: 'Car loan',
      type: LiabilityType.vehicle,
      balance: 5000,
      emiAmount: 250,
      interestRate: 9.5,
      dueDay: 5,
    ));
    await svc.cancelLiabilityReminders('l1');
    await svc.cancelAll();
  });
}

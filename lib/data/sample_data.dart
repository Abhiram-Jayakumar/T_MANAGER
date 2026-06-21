import '../models/focus_session.dart';
import '../models/task.dart';

/// Hard-coded sample content so the UI shell renders realistically before the
/// Firebase / AI data layer is wired in.
abstract final class SampleData {
  SampleData._();

  static const String userName = 'Alex';
  static const String workspaceName = 'Personal workspace';
  static const String userInitials = 'AS';
  static const int unreadNotifications = 4;

  static List<Task> tasks() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    return <Task>[
      Task(
        id: 't1',
        title: 'Finish Q3 product roadmap',
        category: TaskCategory.work,
        priority: TaskPriority.critical,
        dueAt: now.add(const Duration(hours: 2)),
        estimatedMinutes: 90,
        actualSeconds: 35 * 60,
        reminder: TaskReminder.min30,
      ),
      Task(
        id: 't2',
        title: 'Morning workout — upper body',
        category: TaskCategory.health,
        priority: TaskPriority.medium,
        dueAt: now.add(const Duration(hours: 5)),
        estimatedMinutes: 45,
      ),
      Task(
        id: 't3',
        title: 'Read 20 pages — "Deep Work"',
        category: TaskCategory.learning,
        priority: TaskPriority.low,
        dueAt: now.add(const Duration(hours: 8)),
        estimatedMinutes: 30,
      ),
      Task(
        id: 't4',
        title: 'Pay credit card bill',
        category: TaskCategory.finance,
        priority: TaskPriority.high,
        dueAt: now.subtract(const Duration(hours: 1)),
        estimatedMinutes: 10,
        reminder: TaskReminder.hour1,
      ),
      // A couple already completed today so the dashboard isn't empty.
      Task(
        id: 't5',
        title: 'Inbox zero & daily standup',
        category: TaskCategory.work,
        priority: TaskPriority.medium,
        dueAt: today.add(const Duration(hours: 9)),
        estimatedMinutes: 30,
        actualSeconds: 28 * 60,
        isDone: true,
        completedAt: today.add(const Duration(hours: 9, minutes: 30)),
      ),
      Task(
        id: 't6',
        title: 'Plan the day',
        category: TaskCategory.personal,
        priority: TaskPriority.low,
        dueAt: today.add(const Duration(hours: 8)),
        estimatedMinutes: 15,
        actualSeconds: 12 * 60,
        isDone: true,
        completedAt: today.add(const Duration(hours: 8, minutes: 12)),
      ),
    ];
  }

  /// Focus sessions spread across the last week for the trend chart.
  static List<FocusSession> sessions() {
    final DateTime now = DateTime.now();
    final DateTime today = DateTime(now.year, now.month, now.day);
    const List<int> minutesPerDayAgo = <int>[110, 65, 95, 40, 130, 80, 75];
    final List<FocusSession> out = <FocusSession>[];
    for (int dayAgo = 0; dayAgo < minutesPerDayAgo.length; dayAgo++) {
      final DateTime day = today.subtract(Duration(days: dayAgo));
      out.add(FocusSession(
        id: 's$dayAgo',
        taskId: 't1',
        startedAt: day.add(const Duration(hours: 10)),
        seconds: minutesPerDayAgo[dayAgo] * 60,
      ));
    }
    return out;
  }

  // AI coach card copy. The real coach (Groq) needs an API key; this is a
  // generic, non-fabricated preview that doesn't reference any sample data.
  static const String aiInsight =
      'Your AI coach will turn your tasks, focus sessions and spending into a '
      'daily plan and gentle nudges — switched on in a later update.';
}

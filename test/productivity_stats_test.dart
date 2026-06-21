import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/models/focus_session.dart';
import 'package:t_manager/models/task.dart';
import 'package:t_manager/utils/productivity_stats.dart';

void main() {
  final DateTime now = DateTime(2026, 6, 20, 12, 0);
  DateTime day(int ago) => DateTime(2026, 6, 20).subtract(Duration(days: ago));

  Task task(String id,
          {bool done = false,
          DateTime? completedAt,
          int secs = 0,
          DateTime? dueAt}) =>
      Task(
        id: id,
        title: id,
        category: TaskCategory.work,
        priority: TaskPriority.medium,
        dueAt: dueAt ?? now,
        isDone: done,
        completedAt: completedAt,
        actualSeconds: secs,
      );

  test('counts today completions and planned tasks', () {
    final List<Task> tasks = <Task>[
      task('a', done: true, completedAt: now, secs: 1800),
      task('b'), // due today, open
      task('c', done: true, completedAt: day(2), dueAt: day(2)), // earlier
    ];
    final ProductivityStats s = ProductivityStats.from(tasks, <FocusSession>[], now: now);
    expect(s.tasksCompletedToday, 1);
    expect(s.tasksPlannedToday, 2); // a (completed today) + b (due today)
    expect(s.completionPercent, 50);
  });

  test('weekly series has 7 entries ending today with correct minutes', () {
    final List<FocusSession> sessions = <FocusSession>[
      FocusSession(id: '1', taskId: 'a', startedAt: now, seconds: 3600), // today
      FocusSession(
          id: '2', taskId: 'a', startedAt: day(1), seconds: 1800), // yesterday
    ];
    final ProductivityStats s = ProductivityStats.from(<Task>[], sessions, now: now);
    expect(s.weekly.length, 7);
    expect(s.weekly.last.minutes, 60); // today
    expect(s.weekly[5].minutes, 30); // yesterday (index 5 of 0..6)
    expect(s.focusMinutesToday, 60);
    expect(s.focusMinutesWeek, 90);
    expect(s.peakWeeklyMinutes, 60);
  });

  test('monthly series has 6 buckets ending this month with correct totals', () {
    final List<FocusSession> sessions = <FocusSession>[
      FocusSession(
          id: '1', taskId: 'a', startedAt: now, seconds: 3600), // this month
      FocusSession(
          id: '2',
          taskId: 'b',
          startedAt: DateTime(2026, 4, 10),
          seconds: 1800), // two months back
    ];
    final List<Task> tasks = <Task>[
      task('a', done: true, completedAt: now), // completed this month
      task('b', done: true, completedAt: DateTime(2026, 4, 10)),
    ];
    final ProductivityStats s = ProductivityStats.from(tasks, sessions, now: now);
    expect(s.monthly.length, 6);
    expect(s.monthly.last.month.month, 6); // June, current
    expect(s.monthly.last.minutes, 60);
    expect(s.monthly.last.tasksCompleted, 1);
    expect(s.monthly.last.monthAbbrev, 'Jun');
    // April bucket is index 4 (Jan..Jun → 1..6, six months back to Jan).
    final MonthlyFocus april =
        s.monthly.firstWhere((MonthlyFocus m) => m.month.month == 4);
    expect(april.minutes, 30);
    expect(april.tasksCompleted, 1);
    expect(s.peakMonthlyMinutes, 60);
  });

  test('average completion minutes across tracked done tasks', () {
    final List<Task> tasks = <Task>[
      task('a', done: true, completedAt: now, secs: 600), // 10m
      task('b', done: true, completedAt: now, secs: 1800), // 30m
      task('c'), // open, ignored
    ];
    final ProductivityStats s = ProductivityStats.from(tasks, <FocusSession>[], now: now);
    expect(s.avgCompletionMinutes, 20);
  });
}

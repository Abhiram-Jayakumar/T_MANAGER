import '../models/focus_session.dart';
import '../models/task.dart';

/// One day's focus total, used by the weekly trend chart.
class DailyFocus {
  const DailyFocus({required this.day, required this.minutes});

  final DateTime day;
  final int minutes;

  /// Single-letter weekday label (M T W T F S S).
  String get weekdayLetter =>
      const <String>['M', 'T', 'W', 'T', 'F', 'S', 'S'][day.weekday - 1];
}

/// One calendar month's totals, used by the monthly trend chart.
class MonthlyFocus {
  const MonthlyFocus({
    required this.month,
    required this.minutes,
    required this.tasksCompleted,
  });

  /// First day of the month this bucket represents.
  final DateTime month;
  final int minutes;
  final int tasksCompleted;

  /// Three-letter month label (Jan … Dec).
  String get monthAbbrev => const <String>[
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ][month.month - 1];
}

/// Derived productivity metrics, computed purely from tasks + focus sessions so
/// it can be unit-tested without any UI or plugins.
class ProductivityStats {
  const ProductivityStats({
    required this.tasksCompletedToday,
    required this.tasksPlannedToday,
    required this.focusMinutesToday,
    required this.focusMinutesWeek,
    required this.weekly,
    required this.monthly,
    required this.avgCompletionMinutes,
  });

  final int tasksCompletedToday;
  final int tasksPlannedToday;
  final int focusMinutesToday;
  final int focusMinutesWeek;

  /// Oldest → newest, always 7 entries ending today.
  final List<DailyFocus> weekly;

  /// Oldest → newest, always 6 entries ending with the current month.
  final List<MonthlyFocus> monthly;

  /// Average tracked minutes across completed tasks (0 if none).
  final int avgCompletionMinutes;

  /// 0..1 — share of today's planned tasks that are done.
  double get completionRate =>
      tasksPlannedToday == 0 ? 0 : tasksCompletedToday / tasksPlannedToday;

  int get completionPercent => (completionRate * 100).round();

  int get peakWeeklyMinutes =>
      weekly.fold(0, (int m, DailyFocus d) => d.minutes > m ? d.minutes : m);

  int get peakMonthlyMinutes =>
      monthly.fold(0, (int m, MonthlyFocus d) => d.minutes > m ? d.minutes : m);

  static bool _sameDay(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month && a.day == b.day;

  static bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  factory ProductivityStats.from(
    List<Task> tasks,
    List<FocusSession> sessions, {
    DateTime? now,
  }) {
    final DateTime ref = now ?? DateTime.now();
    final DateTime today = DateTime(ref.year, ref.month, ref.day);

    // Today's tasks.
    final List<Task> completedToday = tasks
        .where((Task t) =>
            t.isDone && t.completedAt != null && _sameDay(t.completedAt!, today))
        .toList();
    final List<Task> dueOrDoneToday = tasks
        .where((Task t) =>
            _sameDay(t.dueAt, today) ||
            (t.completedAt != null && _sameDay(t.completedAt!, today)))
        .toList();

    // Weekly focus buckets (last 7 days, oldest → newest).
    final List<DailyFocus> weekly = <DailyFocus>[];
    int weekMinutes = 0;
    int todayMinutes = 0;
    for (int i = 6; i >= 0; i--) {
      final DateTime day = today.subtract(Duration(days: i));
      final int secs = sessions
          .where((FocusSession s) => _sameDay(s.startedAt, day))
          .fold(0, (int sum, FocusSession s) => sum + s.seconds);
      final int mins = secs ~/ 60;
      weekly.add(DailyFocus(day: day, minutes: mins));
      weekMinutes += mins;
      if (i == 0) todayMinutes = mins;
    }

    // Monthly buckets (last 6 calendar months, oldest → newest).
    final List<MonthlyFocus> monthly = <MonthlyFocus>[];
    for (int i = 5; i >= 0; i--) {
      // Step back i months from the current month.
      final DateTime month = DateTime(ref.year, ref.month - i, 1);
      final int secs = sessions
          .where((FocusSession s) => _sameMonth(s.startedAt, month))
          .fold(0, (int sum, FocusSession s) => sum + s.seconds);
      final int done = tasks
          .where((Task t) =>
              t.isDone &&
              t.completedAt != null &&
              _sameMonth(t.completedAt!, month))
          .length;
      monthly.add(MonthlyFocus(
        month: month,
        minutes: secs ~/ 60,
        tasksCompleted: done,
      ));
    }

    // Average completion time across all completed tasks with tracked time.
    final List<Task> trackedDone = tasks
        .where((Task t) => t.isDone && t.actualSeconds > 0)
        .toList();
    final int avg = trackedDone.isEmpty
        ? 0
        : trackedDone.fold(0, (int s, Task t) => s + t.actualSeconds) ~/
            trackedDone.length ~/
            60;

    return ProductivityStats(
      tasksCompletedToday: completedToday.length,
      tasksPlannedToday: dueOrDoneToday.length,
      focusMinutesToday: todayMinutes,
      focusMinutesWeek: weekMinutes,
      weekly: weekly,
      monthly: monthly,
      avgCompletionMinutes: avg,
    );
  }
}

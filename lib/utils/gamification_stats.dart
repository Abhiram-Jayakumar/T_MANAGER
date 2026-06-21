import 'package:flutter/material.dart';

import '../models/achievement.dart';
import '../models/focus_session.dart';
import '../models/task.dart';
import 'finance_stats.dart';

/// Points, level, streak and badges derived from the user's activity.
/// Pure and deterministic so it can be unit-tested.
class GamificationStats {
  const GamificationStats({
    required this.points,
    required this.level,
    required this.streakDays,
    required this.badges,
  });

  final int points;
  final AchievementLevel level;
  final int streakDays;
  final List<AchievementBadge> badges;

  int get earnedBadges => badges.where((AchievementBadge b) => b.earned).length;

  /// 0..1 progress from the current level toward the next.
  double get levelProgress {
    final AchievementLevel? next = level.next;
    if (next == null) return 1;
    final int span = next.threshold - level.threshold;
    if (span <= 0) return 1;
    return ((points - level.threshold) / span).clamp(0, 1).toDouble();
  }

  int get pointsToNext {
    final AchievementLevel? next = level.next;
    if (next == null) return 0;
    return (next.threshold - points).clamp(0, next.threshold);
  }

  static DateTime _day(DateTime d) => DateTime(d.year, d.month, d.day);

  factory GamificationStats.from({
    required List<Task> tasks,
    required List<FocusSession> sessions,
    required FinanceStats finance,
    DateTime? now,
  }) {
    final DateTime ref = now ?? DateTime.now();
    final DateTime today = _day(ref);

    final int completed = tasks.where((Task t) => t.isDone).length;
    final int focusMinutesTotal =
        sessions.fold(0, (int s, FocusSession x) => s + x.seconds) ~/ 60;
    final int focusMinutesWeek = sessions
            .where((FocusSession x) =>
                today.difference(_day(x.startedAt)).inDays < 7)
            .fold(0, (int s, FocusSession x) => s + x.seconds) ~/
        60;

    // Streak: consecutive days (ending today or yesterday) with any activity.
    final Set<DateTime> activeDays = <DateTime>{
      for (final FocusSession s in sessions) _day(s.startedAt),
      for (final Task t in tasks)
        if (t.completedAt != null) _day(t.completedAt!),
    };
    int streak = 0;
    DateTime? cursor;
    if (activeDays.contains(today)) {
      cursor = today;
    } else if (activeDays.contains(today.subtract(const Duration(days: 1)))) {
      cursor = today.subtract(const Duration(days: 1));
    }
    while (cursor != null && activeDays.contains(cursor)) {
      streak++;
      cursor = cursor.subtract(const Duration(days: 1));
    }

    final int points = completed * 15 +
        focusMinutesTotal +
        streak * 10 +
        (finance.savingsRate > 0 ? 60 : 0);

    final List<AchievementBadge> badges = <AchievementBadge>[
      AchievementBadge(
        id: 'first_focus',
        label: 'First Focus',
        icon: Icons.bolt_rounded,
        hint: 'Complete a focus session',
        earned: sessions.isNotEmpty,
      ),
      AchievementBadge(
        id: 'deep_week',
        label: 'Deep Week',
        icon: Icons.local_fire_department_rounded,
        hint: '5h+ of focus in a week',
        earned: focusMinutesWeek >= 300,
      ),
      AchievementBadge(
        id: 'task_crusher',
        label: 'Task Crusher',
        icon: Icons.task_alt_rounded,
        hint: 'Complete 5 tasks',
        earned: completed >= 5,
      ),
      AchievementBadge(
        id: 'on_a_roll',
        label: 'On a Roll',
        icon: Icons.whatshot_rounded,
        hint: '3-day activity streak',
        earned: streak >= 3,
      ),
      AchievementBadge(
        id: 'smart_saver',
        label: 'Smart Saver',
        icon: Icons.savings_rounded,
        hint: 'Save money this month',
        earned: finance.savingsRate > 0,
      ),
      AchievementBadge(
        id: 'strategist',
        label: 'Strategist',
        icon: Icons.emoji_events_rounded,
        hint: 'Reach 800 points',
        earned: points >= AchievementLevel.strategist.threshold,
      ),
    ];

    return GamificationStats(
      points: points,
      level: AchievementLevel.forPoints(points),
      streakDays: streak,
      badges: badges,
    );
  }
}

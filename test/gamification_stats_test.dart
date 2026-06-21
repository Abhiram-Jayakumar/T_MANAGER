import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/models/achievement.dart';
import 'package:t_manager/models/focus_session.dart';
import 'package:t_manager/models/liability.dart';
import 'package:t_manager/models/money.dart';
import 'package:t_manager/models/task.dart';
import 'package:t_manager/utils/finance_stats.dart';
import 'package:t_manager/utils/gamification_stats.dart';

void main() {
  final DateTime now = DateTime(2026, 6, 20, 12);
  DateTime day(int ago) =>
      DateTime(2026, 6, 20).subtract(Duration(days: ago));

  Task done(String id, DateTime at) => Task(
        id: id,
        title: id,
        category: TaskCategory.work,
        priority: TaskPriority.medium,
        dueAt: at,
        isDone: true,
        completedAt: at,
      );

  FinanceStats noFinance() =>
      FinanceStats.from(<MoneyTransaction>[], <Liability>[], now: now);

  test('level rises with points', () {
    expect(AchievementLevel.forPoints(0), AchievementLevel.beginner);
    expect(AchievementLevel.forPoints(200), AchievementLevel.consistent);
    expect(AchievementLevel.forPoints(1600), AchievementLevel.elite);
  });

  test('computes a consecutive-day streak ending today', () {
    final List<FocusSession> sessions = <FocusSession>[
      FocusSession(id: '0', taskId: 'focus', startedAt: day(0), seconds: 600),
      FocusSession(id: '1', taskId: 'focus', startedAt: day(1), seconds: 600),
      FocusSession(id: '2', taskId: 'focus', startedAt: day(2), seconds: 600),
      // gap at day 3
      FocusSession(id: '4', taskId: 'focus', startedAt: day(4), seconds: 600),
    ];
    final GamificationStats g = GamificationStats.from(
      tasks: <Task>[],
      sessions: sessions,
      finance: noFinance(),
      now: now,
    );
    expect(g.streakDays, 3);
  });

  test('awards badges from activity', () {
    final List<Task> tasks =
        List<Task>.generate(5, (int i) => done('t$i', now));
    final List<FocusSession> sessions = <FocusSession>[
      FocusSession(id: 's', taskId: 'focus', startedAt: now, seconds: 1800),
    ];
    final GamificationStats g = GamificationStats.from(
      tasks: tasks,
      sessions: sessions,
      finance: noFinance(),
      now: now,
    );
    final Set<String> earned = g.badges
        .where((AchievementBadge b) => b.earned)
        .map((AchievementBadge b) => b.id)
        .toSet();
    expect(earned, contains('first_focus'));
    expect(earned, contains('task_crusher'));
    expect(g.points, greaterThan(0));
  });
}

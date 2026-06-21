import 'package:flutter/material.dart';

import '../../../models/task.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/icon_chip.dart';

/// A single derived notification row — built from a [Task] plus the reason it's
/// worth surfacing.
class _Notice {
  const _Notice({
    required this.task,
    required this.group,
    required this.line,
  });

  final Task task;
  final _Group group;
  final String line;
}

enum _Group { overdue, today, upcoming }

/// Builds the prioritized notification list from the open tasks: overdue first,
/// then due today, then the next few upcoming.
List<_Notice> _buildNotices(List<Task> tasks, {DateTime? now}) {
  final DateTime base = now ?? DateTime.now();
  final DateTime endOfToday =
      DateTime(base.year, base.month, base.day, 23, 59, 59);

  final List<Task> open = tasks.where((Task t) => !t.isDone).toList()
    ..sort((Task a, Task b) => a.dueAt.compareTo(b.dueAt));

  final List<_Notice> overdue = <_Notice>[];
  final List<_Notice> today = <_Notice>[];
  final List<_Notice> upcoming = <_Notice>[];

  for (final Task t in open) {
    if (t.dueAt.isBefore(base)) {
      overdue.add(_Notice(
        task: t,
        group: _Group.overdue,
        line: 'Was due ${Formatters.shortDate(t.dueAt)}',
      ));
    } else if (!t.dueAt.isAfter(endOfToday)) {
      today.add(_Notice(
        task: t,
        group: _Group.today,
        line: 'Due ${Formatters.dueLabel(t.dueAt)}',
      ));
    } else {
      upcoming.add(_Notice(
        task: t,
        group: _Group.upcoming,
        line: 'Due ${Formatters.dueInDays(t.dueAt, base)} · '
            '${Formatters.dueLabel(t.dueAt)}',
      ));
    }
  }

  return <_Notice>[
    ...overdue,
    ...today,
    ...upcoming.take(5),
  ];
}

/// Number of items that warrant the header badge: everything overdue or due
/// today.
int notificationBadgeCount(List<Task> tasks, {DateTime? now}) {
  final DateTime base = now ?? DateTime.now();
  final DateTime endOfToday =
      DateTime(base.year, base.month, base.day, 23, 59, 59);
  return tasks
      .where((Task t) => !t.isDone && !t.dueAt.isAfter(endOfToday))
      .length;
}

/// Opens the notifications panel as a rounded bottom sheet.
Future<void> showNotificationsSheet(BuildContext context, List<Task> tasks) {
  return showModalBottomSheet<void>(
    context: context,
    backgroundColor: AppColors.surface,
    isScrollControlled: true,
    shape: const RoundedRectangleBorder(
      borderRadius:
          BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
    ),
    builder: (BuildContext context) => _NotificationsSheet(tasks: tasks),
  );
}

class _NotificationsSheet extends StatelessWidget {
  const _NotificationsSheet({required this.tasks});

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final List<_Notice> notices = _buildNotices(tasks);

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenX,
          AppSpacing.sm,
          AppSpacing.screenX,
          AppSpacing.lg,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            // Grab handle.
            Center(
              child: Container(
                width: 40,
                height: 4,
                margin: const EdgeInsets.only(bottom: AppSpacing.md),
                decoration: BoxDecoration(
                  color: AppColors.border,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Row(
              children: <Widget>[
                Text('Notifications', style: text.titleLarge),
                const Spacer(),
                if (notices.isNotEmpty)
                  Text('${notices.length}',
                      style: text.labelMedium
                          ?.copyWith(color: AppColors.textSecondary)),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            if (notices.isEmpty)
              const _EmptyState()
            else
              Flexible(
                child: ListView.separated(
                  shrinkWrap: true,
                  padding: EdgeInsets.zero,
                  itemCount: notices.length,
                  separatorBuilder: (_, _) =>
                      const SizedBox(height: AppSpacing.sm),
                  itemBuilder: (BuildContext context, int i) =>
                      _NoticeTile(notice: notices[i]),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _NoticeTile extends StatelessWidget {
  const _NoticeTile({required this.notice});

  final _Notice notice;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TaskCategory cat = notice.task.category;
    final bool overdue = notice.group == _Group.overdue;
    final Color lineColor =
        overdue ? AppColors.danger : AppColors.textSecondary;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.sm),
      decoration: BoxDecoration(
        color: AppColors.canvas,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          IconChip.tinted(cat.icon,
              tint: cat.tint, color: cat.color, size: 40, iconSize: 20),
          const SizedBox(width: AppSpacing.sm),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text(notice.task.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.titleSmall),
                const SizedBox(height: 2),
                Row(
                  children: <Widget>[
                    if (overdue)
                      const Padding(
                        padding: EdgeInsets.only(right: 4),
                        child: Icon(Icons.error_outline_rounded,
                            size: 14, color: AppColors.danger),
                      ),
                    Flexible(
                      child: Text(notice.line,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: text.bodySmall?.copyWith(color: lineColor)),
                    ),
                  ],
                ),
              ],
            ),
          ),
          Container(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.xs, vertical: 2),
            decoration: BoxDecoration(
              color: notice.task.priority.tint,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
            child: Text(notice.task.priority.label,
                style: text.labelSmall
                    ?.copyWith(color: notice.task.priority.color)),
          ),
        ],
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: AppSpacing.xl),
      child: Center(
        child: Column(
          children: <Widget>[
            Container(
              width: 56,
              height: 56,
              decoration: BoxDecoration(
                color: AppColors.successTint,
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.notifications_off_outlined,
                  color: AppColors.success, size: 26),
            ),
            const SizedBox(height: AppSpacing.md),
            Text("You're all caught up", style: text.titleSmall),
            const SizedBox(height: 2),
            Text('No overdue or upcoming tasks',
                style: text.bodySmall, textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}

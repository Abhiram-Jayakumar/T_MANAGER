import 'package:flutter/material.dart';

import '../../../models/task.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/formatters.dart';
import '../../../widgets/icon_chip.dart';

/// A single task row: completion toggle, category glyph, title + meta (with a
/// priority chip), and an optional [trailing] control (e.g. the timer button).
/// Tapping the body edits; tapping the circle completes.
class TaskTile extends StatelessWidget {
  const TaskTile({
    super.key,
    required this.task,
    required this.onToggle,
    required this.onTap,
    this.trailing,
  });

  final Task task;
  final VoidCallback onToggle;
  final VoidCallback onTap;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool done = task.isDone;

    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.lg),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.lg),
            border: Border.all(color: AppColors.border),
          ),
          padding: const EdgeInsets.all(AppSpacing.sm),
          child: Row(
            children: <Widget>[
              _CheckCircle(done: done, color: task.category.color, onTap: onToggle),
              const SizedBox(width: AppSpacing.sm),
              IconChip.tinted(
                task.category.icon,
                tint: task.category.tint,
                color: task.category.color,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(
                        color: done ? AppColors.textTertiary : AppColors.textPrimary,
                        decoration: done ? TextDecoration.lineThrough : null,
                        decorationColor: AppColors.textTertiary,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Row(
                      children: <Widget>[
                        PriorityChip(priority: task.priority),
                        const SizedBox(width: AppSpacing.xs),
                        Icon(
                          Icons.schedule_rounded,
                          size: 13,
                          color: task.isOverdue
                              ? AppColors.danger
                              : AppColors.textTertiary,
                        ),
                        const SizedBox(width: 2),
                        Flexible(
                          child: Text(
                            task.actualSeconds > 0 && !done
                                ? '${Formatters.dueLabel(task.dueAt)} · ${Formatters.duration(task.actualSeconds ~/ 60)} tracked'
                                : Formatters.dueLabel(task.dueAt),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: text.bodySmall?.copyWith(
                              color: task.isOverdue ? AppColors.danger : null,
                              fontWeight: task.isOverdue
                                  ? FontWeight.w700
                                  : FontWeight.w500,
                            ),
                          ),
                        ),
                        if (task.reminder.isEnabled && !done) ...<Widget>[
                          const SizedBox(width: 4),
                          Icon(Icons.notifications_active_outlined,
                              size: 13, color: AppColors.textTertiary),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
              if (trailing != null) ...<Widget>[
                const SizedBox(width: AppSpacing.xs),
                trailing!,
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Small colored dot + label conveying priority (color is never the only cue).
class PriorityChip extends StatelessWidget {
  const PriorityChip({super.key, required this.priority});

  final TaskPriority priority;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.xs, vertical: 4),
      decoration: BoxDecoration(
        color: priority.tint,
        borderRadius: BorderRadius.circular(AppRadius.sm),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Container(
            width: 6,
            height: 6,
            decoration: BoxDecoration(color: priority.color, shape: BoxShape.circle),
          ),
          const SizedBox(width: 4),
          Text(
            priority.label,
            style: Theme.of(context)
                .textTheme
                .labelSmall
                ?.copyWith(color: priority.color, fontWeight: FontWeight.w700),
          ),
        ],
      ),
    );
  }
}

class _CheckCircle extends StatelessWidget {
  const _CheckCircle({
    required this.done,
    required this.color,
    required this.onTap,
  });

  final bool done;
  final Color color;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      checked: done,
      label: done ? 'Mark task incomplete' : 'Mark task complete',
      child: InkResponse(
        onTap: onTap,
        radius: 24,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 160),
          width: 26,
          height: 26,
          decoration: BoxDecoration(
            color: done ? AppColors.success : Colors.transparent,
            shape: BoxShape.circle,
            border: Border.all(
              color: done ? AppColors.success : AppColors.borderStrong,
              width: 2,
            ),
          ),
          child: done
              ? const Icon(Icons.check_rounded, size: 16, color: AppColors.onInkStatic)
              : null,
        ),
      ),
    );
  }
}

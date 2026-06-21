import 'package:flutter/material.dart';

import '../../models/liability.dart';
import '../../models/task.dart';
import '../../state/ai_controller.dart';
import '../../state/ai_memory_store.dart';
import '../../state/finance_store.dart';
import '../../state/task_store.dart';
import '../../state/timer_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_shadows.dart';
import '../../theme/app_spacing.dart';
import '../../utils/finance_stats.dart';
import '../../utils/formatters.dart';
import '../../utils/productivity_stats.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_chip.dart';
import '../../widgets/pill_button.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import 'widgets/home_header.dart';
import 'widgets/weekly_focus_card.dart';

/// The Home tab — a scrollable dashboard of "what matters now": upcoming
/// actions, today's productivity, a money snapshot and an AI coach nudge.
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key, this.onOpenTasks, this.onOpenMoney});

  /// Switches the app shell to the Tasks tab (used by the "Review" action).
  final VoidCallback? onOpenTasks;

  /// Switches the app shell to the Money tab (used by the payment action).
  final VoidCallback? onOpenMoney;

  @override
  Widget build(BuildContext context) {
    final TaskStore store = TaskScope.of(context);
    final TimerController timer = TimerScope.of(context, listen: false);
    final List<Task> open =
        store.tasks.where((Task t) => !t.isDone).toList();
    final Task? urgent = open.isEmpty
        ? null
        : open.firstWhere((Task t) => t.priority == TaskPriority.critical,
            orElse: () => open.first);
    final ProductivityStats stats =
        ProductivityStats.from(store.tasks, store.sessions);
    final FinanceStore finance = FinanceScope.of(context);
    final FinanceStats financeStats =
        FinanceStats.from(finance.transactions, finance.liabilities,
            planned: finance.planned);
    // Soonest-due unpaid debt drives the payment row (sorted soonest-first).
    final List<Liability> unpaid =
        finance.liabilities.where((Liability l) => l.balance > 0).toList();
    final Liability? nextBill = unpaid.isEmpty ? null : unpaid.first;

    return Stack(
      children: <Widget>[
        // Gradient backdrop that fades into the canvas.
        Container(
          height: 340,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: AppColors.headerGradient,
            ),
          ),
        ),
        SafeArea(
          bottom: false,
          child: ListView(
            padding: const EdgeInsets.only(bottom: AppSpacing.xxl),
            children: <Widget>[
              const HomeHeader(),
              const SizedBox(height: AppSpacing.lg),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.screenX),
                child: Column(
                  children: <Widget>[
                    _UpcomingActionsCard(
                        urgent: urgent,
                        nextBill: nextBill,
                        timer: timer,
                        onOpenTasks: onOpenTasks,
                        onOpenMoney: onOpenMoney),
                    const SizedBox(height: AppSpacing.md),
                    _ProductivityCard(stats: stats, openTasks: open),
                    const SizedBox(height: AppSpacing.md),
                    WeeklyFocusCard(stats: stats),
                    const SizedBox(height: AppSpacing.md),
                    _MoneyCard(stats: financeStats, onOpenMoney: onOpenMoney),
                    const SizedBox(height: AppSpacing.md),
                    _AiCoachCard(stats: stats, financeStats: financeStats),
                  ],
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Upcoming actions
// ---------------------------------------------------------------------------
class _UpcomingActionsCard extends StatelessWidget {
  const _UpcomingActionsCard({
    required this.urgent,
    required this.nextBill,
    required this.timer,
    this.onOpenTasks,
    this.onOpenMoney,
  });

  final Task? urgent;
  final Liability? nextBill;
  final TimerController timer;
  final VoidCallback? onOpenTasks;
  final VoidCallback? onOpenMoney;

  @override
  Widget build(BuildContext context) {
    final Task? next = urgent;
    return AppCard(
      padding: const EdgeInsets.all(AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const Padding(
            padding: EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.sm),
            child: SectionHeader(
              icon: Icons.checklist_rounded,
              title: 'Upcoming actions',
            ),
          ),
          if (next == null)
            _ActionRow(
              title: 'No tasks due',
              subtitle: "You're all caught up",
              muted: true,
              action: PillButton(label: 'Review', onPressed: onOpenTasks),
            )
          else
            _ActionRow(
              title: next.title,
              subtitle: 'Due ${Formatters.dueLabel(next.dueAt)} · '
                  '${Formatters.duration(next.estimatedMinutes ?? 30)}',
              action: ListenableBuilder(
                listenable: timer,
                builder: (BuildContext context, _) {
                  final bool running =
                      timer.isActive(next.id) && timer.isRunning;
                  return PillButton.dark(
                    label: running ? 'Pause' : 'Start',
                    onPressed: () => running
                        ? timer.pause()
                        : timer.start(next),
                  );
                },
              ),
            ),
          const Divider(height: AppSpacing.xl),
          _buildBillRow(),
        ],
      ),
    );
  }

  Widget _buildBillRow() {
    final Liability? bill = nextBill;
    if (bill == null) {
      return _ActionRow(
        title: 'No payments due',
        subtitle: "You're all caught up",
        muted: true,
        action: PillButton(label: 'View', onPressed: onOpenMoney),
      );
    }

    final DateTime due = bill.nextDueDate();
    final bool overdue = due.isBefore(DateTime.now());
    final String when =
        overdue ? 'Overdue' : 'Due ${Formatters.dueInDays(due)}';
    return _ActionRow(
      title: '${bill.name} · ${Formatters.money(bill.emiAmount)}',
      subtitle: '$when · ${bill.type.label}',
      action: PillButton.dark(label: 'Pay', onPressed: onOpenMoney),
    );
  }
}

class _ActionRow extends StatelessWidget {
  const _ActionRow({
    required this.title,
    required this.subtitle,
    required this.action,
    this.muted = false,
  });

  final String title;
  final String subtitle;
  final Widget action;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Color titleColor =
        muted ? AppColors.textTertiary : AppColors.textPrimary;
    return Row(
      children: <Widget>[
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.titleSmall?.copyWith(color: titleColor)),
              const SizedBox(height: 2),
              Text(subtitle,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: text.bodySmall),
            ],
          ),
        ),
        const SizedBox(width: AppSpacing.md),
        action,
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Productivity
// ---------------------------------------------------------------------------
class _ProductivityCard extends StatefulWidget {
  const _ProductivityCard({required this.stats, required this.openTasks});

  final ProductivityStats stats;
  final List<Task> openTasks;

  @override
  State<_ProductivityCard> createState() => _ProductivityCardState();
}

class _ProductivityCardState extends State<_ProductivityCard> {
  bool _showDetails = false;

  /// Open tasks sorted by urgency (most critical first), then soonest due.
  List<Task> get _sortedTasks {
    final List<Task> tasks = List<Task>.of(widget.openTasks);
    tasks.sort((Task a, Task b) {
      final int byPriority = b.priority.index.compareTo(a.priority.index);
      if (byPriority != 0) return byPriority;
      return a.dueAt.compareTo(b.dueAt);
    });
    return tasks;
  }

  @override
  Widget build(BuildContext context) {
    final ProductivityStats stats = widget.stats;
    final TextTheme text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.insights_rounded,
            title: "Today's focus",
            actionLabel: _showDetails ? 'Hide' : 'Details',
            onAction: () => setState(() => _showDetails = !_showDetails),
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              ProgressRing(
                value: stats.completionRate,
                size: 88,
                color: AppColors.brand,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('${stats.completionPercent}%',
                        style: text.titleMedium),
                    Text('done', style: text.labelSmall),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xl),
              Expanded(
                child: Column(
                  children: <Widget>[
                    _StatTile(
                      icon: Icons.task_alt_rounded,
                      color: AppColors.success,
                      tint: AppColors.successTint,
                      value:
                          '${stats.tasksCompletedToday}/${stats.tasksPlannedToday}',
                      label: 'Tasks done',
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    _StatTile(
                      icon: Icons.timer_outlined,
                      color: AppColors.brand,
                      tint: AppColors.brandTint,
                      value: Formatters.duration(stats.focusMinutesToday),
                      label: 'Deep focus',
                    ),
                  ],
                ),
              ),
            ],
          ),
          AnimatedSize(
            duration: const Duration(milliseconds: 220),
            curve: Curves.easeInOut,
            alignment: Alignment.topCenter,
            child: _showDetails
                ? _TaskChecklist(tasks: _sortedTasks)
                : const SizedBox(width: double.infinity),
          ),
        ],
      ),
    );
  }
}

/// Inline list of open tasks revealed by the "Details" action — tap a task's
/// circle to mark it complete.
class _TaskChecklist extends StatelessWidget {
  const _TaskChecklist({required this.tasks});

  final List<Task> tasks;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        const Divider(height: AppSpacing.xl),
        Text('To complete', style: text.labelSmall),
        const SizedBox(height: AppSpacing.sm),
        if (tasks.isEmpty)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
            child: Text('Nothing left — all caught up.',
                style: text.bodySmall),
          )
        else
          for (final Task task in tasks)
            _ChecklistRow(task: task),
      ],
    );
  }
}

class _ChecklistRow extends StatelessWidget {
  const _ChecklistRow({required this.task});

  final Task task;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final TaskStore store = TaskScope.of(context);
    return InkWell(
      borderRadius: BorderRadius.circular(AppRadius.sm),
      onTap: () => store.toggleDone(task.id),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
        child: Row(
          children: <Widget>[
            Icon(Icons.radio_button_unchecked_rounded,
                size: 22, color: task.priority.color),
            const SizedBox(width: AppSpacing.sm),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: <Widget>[
                  Text(task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall),
                  const SizedBox(height: 2),
                  Text(
                    task.isOverdue
                        ? 'Overdue · ${task.category.label}'
                        : 'Due ${Formatters.dueLabel(task.dueAt)} · '
                            '${task.category.label}',
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: text.bodySmall?.copyWith(
                      color: task.isOverdue
                          ? AppColors.danger
                          : AppColors.textTertiary,
                    ),
                  ),
                ],
              ),
            ),
            Container(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.xs, vertical: 2),
              decoration: BoxDecoration(
                color: task.priority.tint,
                borderRadius: BorderRadius.circular(AppRadius.sm),
              ),
              child: Text(task.priority.label,
                  style: text.labelSmall?.copyWith(color: task.priority.color)),
            ),
          ],
        ),
      ),
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({
    required this.icon,
    required this.color,
    required this.tint,
    required this.value,
    required this.label,
  });

  final IconData icon;
  final Color color;
  final Color tint;
  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        IconChip.tinted(icon, tint: tint, color: color, size: 40, iconSize: 20),
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(value, style: text.titleSmall),
            Text(label, style: text.labelSmall),
          ],
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Money
// ---------------------------------------------------------------------------
class _MoneyCard extends StatelessWidget {
  const _MoneyCard({required this.stats, this.onOpenMoney});

  final FinanceStats stats;

  /// Switches the app shell to the Money tab.
  final VoidCallback? onOpenMoney;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.account_balance_wallet_outlined,
            title: 'Money',
            actionLabel: 'View all',
            onAction: onOpenMoney,
          ),
          const SizedBox(height: AppSpacing.lg),
          // Savings highlight.
          Text('Saved this month', style: text.bodySmall),
          const SizedBox(height: 2),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: <Widget>[
              Text(Formatters.money(stats.monthSavings),
                  style: text.headlineLarge),
              const SizedBox(width: AppSpacing.xs),
              if (stats.savingsRatePercent > 0)
                Padding(
                  padding: const EdgeInsets.only(bottom: 6),
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.xs, vertical: 2),
                    decoration: BoxDecoration(
                      color: AppColors.successTint,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        const Icon(Icons.arrow_upward_rounded,
                            size: 14, color: AppColors.success),
                        Text('${stats.savingsRatePercent}%',
                            style: text.labelSmall
                                ?.copyWith(color: AppColors.success)),
                      ],
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: _MoneyStat(
                  label: 'Income',
                  value: Formatters.money(stats.monthIncome),
                  color: AppColors.success,
                ),
              ),
              Container(width: 1, height: 36, color: AppColors.border),
              Expanded(
                child: _MoneyStat(
                  label: 'Expenses',
                  value: Formatters.money(stats.monthExpense),
                  color: AppColors.danger,
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MoneyStat extends StatelessWidget {
  const _MoneyStat({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment:
          alignEnd ? CrossAxisAlignment.end : CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(width: 8, height: 8, decoration: BoxDecoration(
              color: color, borderRadius: BorderRadius.circular(2))),
            const SizedBox(width: AppSpacing.xs),
            Text(label, style: text.labelSmall),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, style: text.titleMedium),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// AI coach (Groq)
// ---------------------------------------------------------------------------
class _AiCoachCard extends StatelessWidget {
  const _AiCoachCard({required this.stats, required this.financeStats});

  final ProductivityStats stats;
  final FinanceStats financeStats;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AiController ai = AiScope.of(context);
    final bool configured = ai.isConfigured;
    final String memory = AiMemoryScope.of(context).contextString;

    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.inkStatic, Color(0xFF2A2438)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
        boxShadow: AppShadows.card,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(Icons.auto_awesome_rounded,
                    size: 20, color: Color(0xFFC9B8FF)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text('AI Coach',
                  style: text.titleSmall?.copyWith(color: AppColors.onInkStatic)),
              const Spacer(),
              if (configured && ai.coachStatus == AiStatus.done)
                InkWell(
                  onTap: () =>
                      ai.generateCoach(stats, financeStats, memory: memory),
                  child: const Icon(Icons.refresh_rounded,
                      size: 18, color: Color(0xFFC9B8FF)),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          _body(context, ai, configured, memory),
        ],
      ),
    );
  }

  Widget _body(
      BuildContext context, AiController ai, bool configured, String memory) {
    final TextTheme text = Theme.of(context).textTheme;
    final TextStyle? bodyStyle = text.bodyMedium?.copyWith(
      color: AppColors.onInkStatic.withValues(alpha: 0.85),
      height: 1.55,
    );

    if (!configured) {
      return Text(
        'Add a Groq API key to unlock daily coaching from your tasks, focus '
        'and spending.',
        style: bodyStyle,
      );
    }

    switch (ai.coachStatus) {
      case AiStatus.loading:
        return Row(
          children: <Widget>[
            const SizedBox(
              width: 16,
              height: 16,
              child: CircularProgressIndicator(
                  strokeWidth: 2, color: Color(0xFFC9B8FF)),
            ),
            const SizedBox(width: AppSpacing.sm),
            Text('Thinking…', style: bodyStyle),
          ],
        );
      case AiStatus.done:
        return Text(ai.coachText, style: bodyStyle);
      case AiStatus.error:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(ai.coachText,
                style: bodyStyle?.copyWith(color: const Color(0xFFE9A8AB))),
            const SizedBox(height: AppSpacing.sm),
            _coachButton(context, ai, memory, 'Try again'),
          ],
        );
      case AiStatus.idle:
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text('Get a personalized insight from today\'s activity.',
                style: bodyStyle),
            const SizedBox(height: AppSpacing.md),
            _coachButton(context, ai, memory, 'Get today\'s insight'),
          ],
        );
    }
  }

  Widget _coachButton(
      BuildContext context, AiController ai, String memory, String label) {
    final TextTheme text = Theme.of(context).textTheme;
    return Align(
      alignment: Alignment.centerLeft,
      child: Material(
        color: AppColors.onInkStatic,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: InkWell(
          onTap: () => ai.generateCoach(stats, financeStats, memory: memory),
          borderRadius: BorderRadius.circular(AppRadius.sm),
          child: Padding(
            padding: const EdgeInsets.symmetric(
                horizontal: AppSpacing.md, vertical: AppSpacing.sm),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: <Widget>[
                Text(label,
                    style: text.labelMedium?.copyWith(color: AppColors.inkStatic)),
                const SizedBox(width: AppSpacing.xs),
                const Icon(Icons.auto_awesome_rounded,
                    size: 16, color: AppColors.inkStatic),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

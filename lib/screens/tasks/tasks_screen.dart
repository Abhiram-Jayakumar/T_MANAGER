import 'package:flutter/material.dart';

import '../../models/task.dart';
import '../../state/ai_controller.dart';
import '../../state/task_store.dart';
import '../../state/timer_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/select_chip.dart';
import 'widgets/task_editor_sheet.dart';
import 'widgets/task_tile.dart';
import 'widgets/task_timer_button.dart';

/// How the visible task list is ordered within each group.
enum TaskSort {
  dueDate('Due date', Icons.schedule_rounded),
  priority('Priority', Icons.flag_rounded),
  category('Category', Icons.category_rounded);

  const TaskSort(this.label, this.icon);
  final String label;
  final IconData icon;
}

/// Top-level split of the task list: live work vs. finished history.
enum _TaskView { active, history }

/// The Tasks tab — the smart planner. Lists tasks grouped by Overdue / Today /
/// Upcoming / Completed, with create, edit, complete and swipe-to-delete, plus
/// category filtering and a sort selector.
class TasksScreen extends StatefulWidget {
  const TasksScreen({super.key});

  @override
  State<TasksScreen> createState() => _TasksScreenState();
}

class _TasksScreenState extends State<TasksScreen> {
  /// Selected category filter (null = show all).
  String? _categoryId;
  TaskSort _sort = TaskSort.dueDate;
  _TaskView _view = _TaskView.active;

  @override
  Widget build(BuildContext context) {
    final TaskStore store = TaskScope.of(context);
    final TimerController timer = TimerScope.of(context, listen: false);
    final AiController ai = AiScope.of(context);

    final List<Task> all = store.tasks;
    final List<Task> filtered = _applyFilterSort(all);

    final List<Task> overdue =
        filtered.where((Task t) => t.isOverdue).toList();
    final List<Task> today = filtered
        .where((Task t) => !t.isDone && !t.isOverdue && _isToday(t.dueAt))
        .toList();
    final List<Task> upcoming = filtered
        .where((Task t) => !t.isDone && !t.isOverdue && !_isToday(t.dueAt))
        .toList();
    // History: completed tasks, most recently finished first.
    final List<Task> completed = filtered.where((Task t) => t.isDone).toList()
      ..sort((Task a, Task b) => (b.completedAt ?? b.dueAt)
          .compareTo(a.completedAt ?? a.dueAt));

    final int activeCount = overdue.length + today.length + upcoming.length;

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Header(
              open: store.openCount,
              overdue: store.overdueCount,
              store: store,
              ai: ai),
          if (store.isLoading)
            const Expanded(child: _LoadingSkeleton())
          else if (all.isEmpty)
            const Expanded(child: _EmptyState())
          else ...<Widget>[
            _ViewToggle(
              view: _view,
              activeCount: activeCount,
              historyCount: completed.length,
              onChanged: (_TaskView v) => setState(() => _view = v),
            ),
            _FilterBar(
              categories: store.categories,
              selectedCategoryId: _categoryId,
              sort: _sort,
              onCategory: (String? id) => setState(() => _categoryId = id),
              onSort: (TaskSort s) => setState(() => _sort = s),
            ),
            Expanded(
              child: _view == _TaskView.active
                  ? _buildActive(context, store, timer, ai,
                      filtered: filtered,
                      overdue: overdue,
                      today: today,
                      upcoming: upcoming)
                  : _buildHistory(context, store, timer, ai, completed),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildActive(
    BuildContext context,
    TaskStore store,
    TimerController timer,
    AiController ai, {
    required List<Task> filtered,
    required List<Task> overdue,
    required List<Task> today,
    required List<Task> upcoming,
  }) {
    if (overdue.isEmpty && today.isEmpty && upcoming.isEmpty) {
      return filtered.isEmpty ? const _NoMatches() : const _AllCaughtUp();
    }
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenX, 0, AppSpacing.screenX, AppSpacing.xxl),
      children: <Widget>[
        _group(context, store, timer, ai, 'Overdue', overdue,
            accent: AppColors.danger),
        _group(context, store, timer, ai, 'Today', today),
        _group(context, store, timer, ai, 'Upcoming', upcoming),
      ],
    );
  }

  Widget _buildHistory(
    BuildContext context,
    TaskStore store,
    TimerController timer,
    AiController ai,
    List<Task> completed,
  ) {
    if (completed.isEmpty) return const _NoHistory();
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenX, 0, AppSpacing.screenX, AppSpacing.xxl),
      children: <Widget>[
        _group(context, store, timer, ai, 'Completed', completed),
      ],
    );
  }

  /// Filters by the selected category, then orders by the active sort mode.
  /// [store.tasks] is already completion- then due-sorted, which is the
  /// [TaskSort.dueDate] order, so only the other modes re-sort.
  List<Task> _applyFilterSort(List<Task> tasks) {
    Iterable<Task> result = tasks;
    if (_categoryId != null) {
      result = result.where((Task t) => t.category.id == _categoryId);
    }
    final List<Task> list = result.toList();
    switch (_sort) {
      case TaskSort.dueDate:
        break; // already in due order
      case TaskSort.priority:
        list.sort((Task a, Task b) {
          if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
          final int byPriority = b.priority.index.compareTo(a.priority.index);
          return byPriority != 0 ? byPriority : a.dueAt.compareTo(b.dueAt);
        });
      case TaskSort.category:
        list.sort((Task a, Task b) {
          if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
          final int byCategory = a.category.label.compareTo(b.category.label);
          return byCategory != 0 ? byCategory : a.dueAt.compareTo(b.dueAt);
        });
    }
    return list;
  }

  Widget _group(
    BuildContext context,
    TaskStore store,
    TimerController timer,
    AiController ai,
    String label,
    List<Task> items, {
    Color? accent,
  }) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(top: AppSpacing.lg, bottom: AppSpacing.sm),
          child: Row(
            children: <Widget>[
              Text(
                label.toUpperCase(),
                style: Theme.of(context).textTheme.labelSmall?.copyWith(
                      color: accent ?? AppColors.textTertiary,
                      letterSpacing: 0.6,
                    ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text('${items.length}',
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: accent ?? AppColors.textTertiary,
                      )),
            ],
          ),
        ),
        for (final Task task in items)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Dismissible(
              key: ValueKey<String>(task.id),
              direction: DismissDirection.endToStart,
              background: _deleteBackground(),
              onDismissed: (_) => _deleteWithUndo(context, store, task),
              child: TaskTile(
                task: task,
                onToggle: () {
                  // Completing the active task stops its timer.
                  if (!task.isDone && timer.isActive(task.id)) timer.stop();
                  store.toggleDone(task.id);
                },
                onTap: () => TaskEditorSheet.show(
                  context,
                  store: store,
                  ai: ai,
                  task: task,
                  onDelete: (Task t) => _deleteWithUndo(context, store, t),
                ),
                trailing: task.isDone
                    ? null
                    : TaskTimerButton(controller: timer, task: task),
              ),
            ),
          ),
      ],
    );
  }

  Widget _deleteBackground() {
    return Container(
      alignment: Alignment.centerRight,
      padding: const EdgeInsets.only(right: AppSpacing.lg),
      decoration: BoxDecoration(
        color: AppColors.dangerTint,
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      child: const Icon(Icons.delete_outline_rounded, color: AppColors.danger),
    );
  }

  static void _deleteWithUndo(BuildContext context, TaskStore store, Task task) {
    store.deleteTask(task.id);
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    messenger.clearSnackBars();
    messenger.showSnackBar(
      SnackBar(
        content: Text('Deleted "${task.title}"'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: const Color(0xFFC9B8FF),
          onPressed: () => store.restoreTask(task),
        ),
      ),
    );
  }

  static bool _isToday(DateTime d) {
    final DateTime now = DateTime.now();
    return d.year == now.year && d.month == now.month && d.day == now.day;
  }
}

/// Category filter chips + a sort selector, shown above the list.
class _FilterBar extends StatelessWidget {
  const _FilterBar({
    required this.categories,
    required this.selectedCategoryId,
    required this.sort,
    required this.onCategory,
    required this.onSort,
  });

  final List<TaskCategory> categories;
  final String? selectedCategoryId;
  final TaskSort sort;
  final ValueChanged<String?> onCategory;
  final ValueChanged<TaskSort> onSort;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(top: AppSpacing.xs, bottom: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          Expanded(
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              padding:
                  const EdgeInsets.symmetric(horizontal: AppSpacing.screenX),
              child: Row(
                children: <Widget>[
                  SelectChip(
                    label: 'All',
                    selected: selectedCategoryId == null,
                    onTap: () => onCategory(null),
                  ),
                  for (final TaskCategory c in categories) ...<Widget>[
                    const SizedBox(width: AppSpacing.xs),
                    SelectChip(
                      label: c.label,
                      icon: c.icon,
                      color: c.color,
                      tint: c.tint,
                      selected: selectedCategoryId == c.id,
                      onTap: () => onCategory(c.id),
                    ),
                  ],
                ],
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.only(right: AppSpacing.screenX - 4),
            child: PopupMenuButton<TaskSort>(
              initialValue: sort,
              onSelected: onSort,
              tooltip: 'Sort tasks',
              position: PopupMenuPosition.under,
              icon: Icon(Icons.sort_rounded, color: AppColors.textSecondary),
              itemBuilder: (BuildContext context) => <PopupMenuEntry<TaskSort>>[
                for (final TaskSort s in TaskSort.values)
                  PopupMenuItem<TaskSort>(
                    value: s,
                    child: Row(
                      children: <Widget>[
                        Icon(s.icon,
                            size: 18,
                            color: s == sort
                                ? AppColors.brand
                                : AppColors.textSecondary),
                        const SizedBox(width: AppSpacing.sm),
                        Text('Sort: ${s.label}',
                            style: TextStyle(
                              color: s == sort
                                  ? AppColors.brand
                                  : AppColors.textPrimary,
                              fontWeight:
                                  s == sort ? FontWeight.w700 : FontWeight.w500,
                            )),
                      ],
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Segmented Active / History switch shown above the filter bar.
class _ViewToggle extends StatelessWidget {
  const _ViewToggle({
    required this.view,
    required this.activeCount,
    required this.historyCount,
    required this.onChanged,
  });

  final _TaskView view;
  final int activeCount;
  final int historyCount;
  final ValueChanged<_TaskView> onChanged;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenX, AppSpacing.xs, AppSpacing.screenX, AppSpacing.xs),
      child: Container(
        padding: const EdgeInsets.all(4),
        decoration: BoxDecoration(
          color: AppColors.surfaceMuted,
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
        child: Row(
          children: <Widget>[
            _segment('Active', activeCount, _TaskView.active),
            _segment('History', historyCount, _TaskView.history),
          ],
        ),
      ),
    );
  }

  Widget _segment(String label, int count, _TaskView value) {
    final bool selected = view == value;
    return Expanded(
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => onChanged(value),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 180),
          curve: Curves.easeOut,
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.sm),
          decoration: BoxDecoration(
            color: selected ? AppColors.surface : Colors.transparent,
            borderRadius: BorderRadius.circular(AppRadius.pill),
            boxShadow: selected
                ? <BoxShadow>[
                    BoxShadow(
                      color: const Color(0x14000000),
                      blurRadius: 6,
                      offset: const Offset(0, 2),
                    ),
                  ]
                : null,
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 14,
                  color: selected
                      ? AppColors.textPrimary
                      : AppColors.textSecondary,
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '$count',
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: 13,
                  color:
                      selected ? AppColors.brand : AppColors.textTertiary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({
    required this.open,
    required this.overdue,
    required this.store,
    required this.ai,
  });

  final int open;
  final int overdue;
  final TaskStore store;
  final AiController ai;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenX, AppSpacing.lg, AppSpacing.screenX, AppSpacing.xs),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.center,
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Tasks', style: text.headlineMedium),
                const SizedBox(height: 2),
                Text(
                  overdue > 0
                      ? '$open open · $overdue overdue'
                      : '$open open · all on track',
                  style: text.bodySmall?.copyWith(
                    color: overdue > 0 ? AppColors.danger : AppColors.textSecondary,
                  ),
                ),
              ],
            ),
          ),
          _AddButton(
            onTap: () => TaskEditorSheet.show(context, store: store, ai: ai),
          ),
        ],
      ),
    );
  }
}

class _AddButton extends StatelessWidget {
  const _AddButton({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.ink,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 48,
          height: 48,
          child: Icon(Icons.add_rounded, color: AppColors.onInk, size: 26),
        ),
      ),
    );
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.brandTint,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: const Icon(Icons.checklist_rounded,
                  size: 34, color: AppColors.brand),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('No tasks yet', style: text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Tap the + button to plan your first task.',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Shown when a filter excludes every task.
class _NoMatches extends StatelessWidget {
  const _NoMatches();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.filter_alt_off_outlined,
                size: 40, color: AppColors.textTertiary),
            const SizedBox(height: AppSpacing.sm),
            Text('No tasks in this filter', style: text.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('Pick “All” to see everything.',
                textAlign: TextAlign.center, style: text.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// Active view with no live tasks left — everything is done.
class _AllCaughtUp extends StatelessWidget {
  const _AllCaughtUp();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.successTint,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: const Icon(Icons.task_alt_rounded,
                  size: 34, color: AppColors.success),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('All caught up', style: text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'No active tasks. Finished tasks live in History.',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// History view with nothing completed yet.
class _NoHistory extends StatelessWidget {
  const _NoHistory();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.history_rounded,
                size: 40, color: AppColors.textTertiary),
            const SizedBox(height: AppSpacing.sm),
            Text('No history yet', style: text.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text('Completed tasks will appear here.',
                textAlign: TextAlign.center, style: text.bodyMedium),
          ],
        ),
      ),
    );
  }
}

/// Placeholder rows shown while the store loads from the repository.
class _LoadingSkeleton extends StatelessWidget {
  const _LoadingSkeleton();

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(
          AppSpacing.screenX, AppSpacing.lg, AppSpacing.screenX, AppSpacing.xxl),
      children: <Widget>[
        _bar(width: 90, height: 12),
        const SizedBox(height: AppSpacing.md),
        for (int i = 0; i < 5; i++) ...<Widget>[
          const _SkeletonTile(),
          const SizedBox(height: AppSpacing.sm),
        ],
      ],
    );
  }

  Widget _bar({required double width, required double height}) {
    return Container(
      width: width,
      height: height,
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
    );
  }
}

class _SkeletonTile extends StatelessWidget {
  const _SkeletonTile();

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.lg),
        border: Border.all(color: AppColors.border),
      ),
      child: Row(
        children: <Widget>[
          Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: AppColors.surfaceMuted,
              borderRadius: BorderRadius.circular(AppRadius.sm),
            ),
          ),
          const SizedBox(width: AppSpacing.md),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Container(
                  width: double.infinity,
                  height: 12,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Container(
                  width: 120,
                  height: 10,
                  decoration: BoxDecoration(
                    color: AppColors.surfaceMuted,
                    borderRadius: BorderRadius.circular(AppRadius.pill),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

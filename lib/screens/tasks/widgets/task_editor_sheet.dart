import 'package:flutter/material.dart';
import 'package:intl/intl.dart';

import '../../../models/task.dart';
import '../../../services/ai_service.dart';
import '../../../state/ai_controller.dart';
import '../../../state/task_store.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/category_icons.dart';

/// Bottom sheet to create a new task or edit an existing one.
///
/// On save it writes directly to [TaskStore]. Deletion is delegated to
/// [onDelete] so the caller (the list) can own the undo snackbar.
class TaskEditorSheet extends StatefulWidget {
  const TaskEditorSheet({
    super.key,
    required this.store,
    this.ai,
    this.task,
    this.onDelete,
  });

  final TaskStore store;

  /// When provided and configured, enables the "Autofill with AI" button.
  final AiController? ai;
  final Task? task;
  final ValueChanged<Task>? onDelete;

  static Future<void> show(
    BuildContext context, {
    required TaskStore store,
    AiController? ai,
    Task? task,
    ValueChanged<Task>? onDelete,
  }) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.canvas,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(AppRadius.xl)),
      ),
      builder: (_) =>
          TaskEditorSheet(store: store, ai: ai, task: task, onDelete: onDelete),
    );
  }

  @override
  State<TaskEditorSheet> createState() => _TaskEditorSheetState();
}

class _TaskEditorSheetState extends State<TaskEditorSheet> {
  late final TextEditingController _title;
  late final TextEditingController _description;
  final GlobalKey<FormState> _formKey = GlobalKey<FormState>();

  late TaskCategory _category;
  late TaskPriority _priority;
  late DateTime _dueAt;
  int? _estimatedMinutes;
  late TaskReminder _reminder;
  bool _suggesting = false;

  bool get _isEditing => widget.task != null;
  bool get _aiEnabled => widget.ai?.isConfigured ?? false;

  @override
  void initState() {
    super.initState();
    final Task? t = widget.task;
    _title = TextEditingController(text: t?.title ?? '');
    _description = TextEditingController(text: t?.description ?? '');
    _category = t?.category ?? widget.store.categories.first;
    _priority = t?.priority ?? TaskPriority.medium;
    _dueAt = t?.dueAt ?? _defaultDue();
    _estimatedMinutes = t?.estimatedMinutes ?? 30;
    _reminder = t?.reminder ?? TaskReminder.min30;
  }

  DateTime _defaultDue() {
    final DateTime now = DateTime.now();
    return DateTime(now.year, now.month, now.day, now.hour + 1);
  }

  @override
  void dispose() {
    _title.dispose();
    _description.dispose();
    super.dispose();
  }

  void _save() {
    if (!_formKey.currentState!.validate()) return;
    final Task draft = (widget.task ??
            Task(
              id: 't${DateTime.now().microsecondsSinceEpoch}',
              title: '',
              category: _category,
              priority: _priority,
              dueAt: _dueAt,
            ))
        .copyWith(
      title: _title.text.trim(),
      description: _description.text.trim(),
      category: _category,
      priority: _priority,
      dueAt: _dueAt,
      estimatedMinutes: _estimatedMinutes,
      reminder: _reminder,
    );

    if (_isEditing) {
      widget.store.updateTask(draft);
    } else {
      widget.store.addTask(draft);
    }
    Navigator.of(context).pop();
  }

  Future<void> _suggest() async {
    final String title = _title.text.trim();
    final ScaffoldMessengerState messenger = ScaffoldMessenger.of(context);
    if (title.isEmpty) {
      messenger.showSnackBar(
        const SnackBar(content: Text('Enter a title first')),
      );
      return;
    }
    setState(() => _suggesting = true);
    try {
      final TaskSuggestion s = await widget.ai!.suggestTask(title);
      if (!mounted) return;
      setState(() {
        if (s.priority != null) _priority = s.priority!;
        if (s.durationMinutes != null) _estimatedMinutes = s.durationMinutes;
        if (s.reminder != null) _reminder = s.reminder!;
      });
      if (s.note != null && s.note!.trim().isNotEmpty) {
        messenger.showSnackBar(SnackBar(content: Text('💡 ${s.note}')));
      }
    } on AiException catch (e) {
      messenger.showSnackBar(SnackBar(content: Text(e.message)));
    } catch (_) {
      messenger.showSnackBar(
        const SnackBar(content: Text('AI suggestion failed. Try again.')),
      );
    } finally {
      if (mounted) setState(() => _suggesting = false);
    }
  }

  Future<void> _pickDate() async {
    final DateTime? date = await showDatePicker(
      context: context,
      initialDate: _dueAt,
      firstDate: DateTime.now().subtract(const Duration(days: 1)),
      lastDate: DateTime.now().add(const Duration(days: 365 * 3)),
    );
    if (date == null || !mounted) return;
    setState(() {
      _dueAt = DateTime(date.year, date.month, date.day, _dueAt.hour, _dueAt.minute);
    });
  }

  Future<void> _pickTime() async {
    final TimeOfDay? time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_dueAt),
    );
    if (time == null || !mounted) return;
    setState(() {
      _dueAt = DateTime(_dueAt.year, _dueAt.month, _dueAt.day, time.hour, time.minute);
    });
  }

  Future<void> _addCustomCategory() async {
    final TaskCategory? created = await showDialog<TaskCategory>(
      context: context,
      builder: (_) => const _NewCategoryDialog(),
    );
    if (created == null) return;
    final TaskCategory stored = widget.store.addCategory(created);
    setState(() => _category = stored);
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double keyboard = MediaQuery.of(context).viewInsets.bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboard),
      child: SafeArea(
        top: false,
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              const SizedBox(height: AppSpacing.sm),
              Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppColors.borderStrong,
                  borderRadius: BorderRadius.circular(AppRadius.pill),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(AppSpacing.lg, AppSpacing.md,
                    AppSpacing.lg, AppSpacing.xs),
                child: Row(
                  children: <Widget>[
                    Text(_isEditing ? 'Edit task' : 'New task',
                        style: text.titleLarge),
                    const Spacer(),
                    if (_isEditing && widget.onDelete != null)
                      IconButton(
                        onPressed: () {
                          final Task t = widget.task!;
                          Navigator.of(context).pop();
                          widget.onDelete!(t);
                        },
                        icon: const Icon(Icons.delete_outline_rounded,
                            color: AppColors.danger),
                        tooltip: 'Delete task',
                      ),
                  ],
                ),
              ),
              Flexible(
                child: ListView(
                  shrinkWrap: true,
                  padding: const EdgeInsets.fromLTRB(
                      AppSpacing.lg, AppSpacing.xs, AppSpacing.lg, AppSpacing.md),
                  children: <Widget>[
                    _Field(
                      label: 'Title',
                      child: TextFormField(
                        controller: _title,
                        textCapitalization: TextCapitalization.sentences,
                        autofocus: !_isEditing,
                        decoration: _inputDecoration('What needs to get done?'),
                        validator: (String? v) =>
                            (v == null || v.trim().isEmpty) ? 'Enter a title' : null,
                      ),
                    ),
                    if (_aiEnabled) ...<Widget>[
                      Align(
                        alignment: Alignment.centerLeft,
                        child: TextButton.icon(
                          onPressed: _suggesting ? null : _suggest,
                          icon: _suggesting
                              ? const SizedBox(
                                  width: 14,
                                  height: 14,
                                  child:
                                      CircularProgressIndicator(strokeWidth: 2),
                                )
                              : const Icon(Icons.auto_awesome_rounded,
                                  size: 16, color: AppColors.brand),
                          label: Text(
                            _suggesting ? 'Thinking…' : 'Autofill with AI',
                            style: Theme.of(context)
                                .textTheme
                                .labelMedium
                                ?.copyWith(color: AppColors.brand),
                          ),
                        ),
                      ),
                      const SizedBox(height: AppSpacing.xs),
                    ],
                    _Field(
                      label: 'Description',
                      child: TextFormField(
                        controller: _description,
                        textCapitalization: TextCapitalization.sentences,
                        minLines: 2,
                        maxLines: 4,
                        decoration: _inputDecoration('Add details (optional)'),
                      ),
                    ),
                    _Field(
                      label: 'Category',
                      child: _CategorySelector(
                        categories: widget.store.categories,
                        selected: _category,
                        onSelect: (TaskCategory c) => setState(() => _category = c),
                        onAddNew: _addCustomCategory,
                      ),
                    ),
                    _Field(
                      label: 'Priority',
                      child: _PrioritySelector(
                        selected: _priority,
                        onSelect: (TaskPriority p) => setState(() => _priority = p),
                      ),
                    ),
                    _Field(
                      label: 'Due',
                      child: Row(
                        children: <Widget>[
                          Expanded(
                            child: _PickerButton(
                              icon: Icons.calendar_today_rounded,
                              label: DateFormat('EEE, d MMM').format(_dueAt),
                              onTap: _pickDate,
                            ),
                          ),
                          const SizedBox(width: AppSpacing.sm),
                          Expanded(
                            child: _PickerButton(
                              icon: Icons.schedule_rounded,
                              label: TimeOfDay.fromDateTime(_dueAt).format(context),
                              onTap: _pickTime,
                            ),
                          ),
                        ],
                      ),
                    ),
                    _Field(
                      label: 'Estimated duration',
                      child: _DurationSelector(
                        selected: _estimatedMinutes,
                        onSelect: (int m) => setState(() => _estimatedMinutes = m),
                      ),
                    ),
                    _Field(
                      label: 'Reminder',
                      child: _ReminderSelector(
                        selected: _reminder,
                        onSelect: (TaskReminder r) =>
                            setState(() => _reminder = r),
                      ),
                    ),
                    const SizedBox(height: AppSpacing.sm),
                    FilledButton(
                      onPressed: _save,
                      child: Text(_isEditing ? 'Save changes' : 'Create task'),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  InputDecoration _inputDecoration(String hint) {
    OutlineInputBorder border(Color c) => OutlineInputBorder(
          borderRadius: BorderRadius.circular(AppRadius.md),
          borderSide: BorderSide(color: c),
        );
    return InputDecoration(
      hintText: hint,
      filled: true,
      fillColor: AppColors.surface,
      contentPadding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.md, vertical: AppSpacing.sm),
      enabledBorder: border(AppColors.border),
      focusedBorder: border(AppColors.brand),
      errorBorder: border(AppColors.danger),
      focusedErrorBorder: border(AppColors.danger),
    );
  }
}

// ---------------------------------------------------------------------------
// Building blocks
// ---------------------------------------------------------------------------
class _Field extends StatelessWidget {
  const _Field({required this.label, required this.child});

  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: AppSpacing.md),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs, left: 2),
            child: Text(label,
                style: Theme.of(context).textTheme.labelMedium),
          ),
          child,
        ],
      ),
    );
  }
}

class _CategorySelector extends StatelessWidget {
  const _CategorySelector({
    required this.categories,
    required this.selected,
    required this.onSelect,
    required this.onAddNew,
  });

  final List<TaskCategory> categories;
  final TaskCategory selected;
  final ValueChanged<TaskCategory> onSelect;
  final VoidCallback onAddNew;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        for (final TaskCategory c in categories)
          _ChoiceChip(
            label: c.label,
            icon: c.icon,
            color: c.color,
            tint: c.tint,
            selected: c.id == selected.id,
            onTap: () => onSelect(c),
          ),
        _ChoiceChip(
          label: 'New',
          icon: Icons.add_rounded,
          color: AppColors.textSecondary,
          tint: AppColors.surfaceMuted,
          selected: false,
          onTap: onAddNew,
        ),
      ],
    );
  }
}

class _PrioritySelector extends StatelessWidget {
  const _PrioritySelector({required this.selected, required this.onSelect});

  final TaskPriority selected;
  final ValueChanged<TaskPriority> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        for (final TaskPriority p in TaskPriority.values)
          _ChoiceChip(
            label: p.label,
            color: p.color,
            tint: p.tint,
            selected: p == selected,
            onTap: () => onSelect(p),
          ),
      ],
    );
  }
}

class _DurationSelector extends StatelessWidget {
  const _DurationSelector({required this.selected, required this.onSelect});

  final int? selected;
  final ValueChanged<int> onSelect;

  static const List<int> _options = <int>[15, 30, 45, 60, 90, 120];

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        for (final int m in _options)
          _ChoiceChip(
            label: m < 60 ? '${m}m' : '${m ~/ 60}h${m % 60 == 0 ? '' : ' ${m % 60}m'}',
            color: AppColors.brand,
            tint: AppColors.brandTint,
            selected: m == selected,
            onTap: () => onSelect(m),
          ),
      ],
    );
  }
}

class _ReminderSelector extends StatelessWidget {
  const _ReminderSelector({required this.selected, required this.onSelect});

  final TaskReminder selected;
  final ValueChanged<TaskReminder> onSelect;

  @override
  Widget build(BuildContext context) {
    return Wrap(
      spacing: AppSpacing.xs,
      runSpacing: AppSpacing.xs,
      children: <Widget>[
        for (final TaskReminder r in TaskReminder.values)
          _ChoiceChip(
            label: r.label,
            icon: r == TaskReminder.none
                ? Icons.notifications_off_outlined
                : Icons.notifications_active_outlined,
            color: r == TaskReminder.none ? AppColors.textSecondary : AppColors.brand,
            tint: r == TaskReminder.none ? AppColors.surfaceMuted : AppColors.brandTint,
            selected: r == selected,
            onTap: () => onSelect(r),
          ),
      ],
    );
  }
}

class _ChoiceChip extends StatelessWidget {
  const _ChoiceChip({
    required this.label,
    required this.color,
    required this.tint,
    required this.selected,
    required this.onTap,
    this.icon,
  });

  final String label;
  final Color color;
  final Color tint;
  final bool selected;
  final VoidCallback onTap;
  final IconData? icon;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: selected ? tint : AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.pill),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.pill),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            border: Border.all(
              color: selected ? color : AppColors.border,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 16, color: selected ? color : AppColors.textSecondary),
                const SizedBox(width: 4),
              ],
              Text(
                label,
                style: Theme.of(context).textTheme.labelMedium?.copyWith(
                      color: selected ? color : AppColors.textSecondary,
                      fontWeight: selected ? FontWeight.w700 : FontWeight.w600,
                    ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _PickerButton extends StatelessWidget {
  const _PickerButton({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: AppColors.surface,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Container(
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: 14),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(AppRadius.md),
            border: Border.all(color: AppColors.border),
          ),
          child: Row(
            children: <Widget>[
              Icon(icon, size: 18, color: AppColors.textSecondary),
              const SizedBox(width: AppSpacing.xs),
              Flexible(
                child: Text(label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: Theme.of(context).textTheme.titleSmall),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// New custom category dialog
// ---------------------------------------------------------------------------
class _NewCategoryDialog extends StatefulWidget {
  const _NewCategoryDialog();

  @override
  State<_NewCategoryDialog> createState() => _NewCategoryDialogState();
}

class _NewCategoryDialogState extends State<_NewCategoryDialog> {
  final TextEditingController _name = TextEditingController();

  static const List<Color> _palette = <Color>[
    AppColors.brand,
    AppColors.info,
    AppColors.success,
    AppColors.warning,
    AppColors.danger,
    Color(0xFFE0529C),
    Color(0xFF13B5C9),
    Color(0xFF8A5A2B),
  ];

  static const List<IconData> _icons = CategoryIcons.options;

  Color _color = _palette.first;
  IconData _icon = _icons.first;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  void _create() {
    final String name = _name.text.trim();
    if (name.isEmpty) return;
    Navigator.of(context).pop(
      TaskCategory(
        id: 'custom_${DateTime.now().millisecondsSinceEpoch}',
        label: name,
        icon: _icon,
        color: _color,
        tint: Color.alphaBlend(_color.withValues(alpha: 0.14), AppColors.surface),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AlertDialog(
      backgroundColor: AppColors.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppRadius.lg),
      ),
      title: Text('New category', style: text.titleLarge),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          TextField(
            controller: _name,
            autofocus: true,
            textCapitalization: TextCapitalization.words,
            decoration: InputDecoration(
              hintText: 'Category name',
              filled: true,
              fillColor: AppColors.canvas,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(AppRadius.md),
                borderSide: BorderSide(color: AppColors.border),
              ),
            ),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Color', style: text.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final Color c in _palette)
                GestureDetector(
                  onTap: () => setState(() => _color = c),
                  child: Container(
                    width: 32,
                    height: 32,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(
                        color: _color == c ? AppColors.ink : Colors.transparent,
                        width: 2.5,
                      ),
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Icon', style: text.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final IconData i in _icons)
                GestureDetector(
                  onTap: () => setState(() => _icon = i),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: _icon == i ? AppColors.brandTint : AppColors.canvas,
                      borderRadius: BorderRadius.circular(AppRadius.sm),
                      border: Border.all(
                        color: _icon == i ? AppColors.brand : AppColors.border,
                      ),
                    ),
                    child: Icon(i,
                        size: 20,
                        color: _icon == i ? AppColors.brand : AppColors.textSecondary),
                  ),
                ),
            ],
          ),
        ],
      ),
      actions: <Widget>[
        TextButton(
          onPressed: () => Navigator.of(context).pop(),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: _create,
          style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
          child: const Text('Add'),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Priority level for a task. Order matters — higher index = more urgent.
enum TaskPriority {
  low('Low', AppColors.info, Color(0xFFE4EEFD)),
  medium('Medium', AppColors.brand, Color(0xFFEDE8FF)),
  high('High', AppColors.warning, Color(0xFFFBF0DC)),
  critical('Critical', AppColors.danger, Color(0xFFFBE6E7));

  const TaskPriority(this.label, this.color, this.tint);

  final String label;
  final Color color;
  final Color tint;
}

/// High-level grouping for a task. A class (not an enum) so users can create
/// their own custom categories alongside the built-in ones.
@immutable
class TaskCategory {
  const TaskCategory({
    required this.id,
    required this.label,
    required this.icon,
    required this.color,
    required this.tint,
  });

  final String id;
  final String label;
  final IconData icon;
  final Color color;
  final Color tint;

  // ---- Built-in categories --------------------------------------------------
  static const TaskCategory personal = TaskCategory(
    id: 'personal',
    label: 'Personal',
    icon: Icons.person_outline,
    color: AppColors.brand,
    tint: Color(0xFFEDE8FF),
  );
  static const TaskCategory work = TaskCategory(
    id: 'work',
    label: 'Work',
    icon: Icons.work_outline,
    color: AppColors.info,
    tint: Color(0xFFE4EEFD),
  );
  static const TaskCategory learning = TaskCategory(
    id: 'learning',
    label: 'Learning',
    icon: Icons.school_outlined,
    color: AppColors.warning,
    tint: Color(0xFFFBF0DC),
  );
  static const TaskCategory health = TaskCategory(
    id: 'health',
    label: 'Health',
    icon: Icons.favorite_outline,
    color: AppColors.danger,
    tint: Color(0xFFFBE6E7),
  );
  static const TaskCategory finance = TaskCategory(
    id: 'finance',
    label: 'Finance',
    icon: Icons.savings_outlined,
    color: AppColors.success,
    tint: Color(0xFFE3F5EC),
  );

  static const List<TaskCategory> defaults = <TaskCategory>[
    personal,
    work,
    learning,
    health,
    finance,
  ];

  @override
  bool operator ==(Object other) =>
      other is TaskCategory && other.id == id;

  @override
  int get hashCode => id.hashCode;
}

/// When to fire a reminder relative to a task's due time.
enum TaskReminder {
  none('No reminder', null),
  onTime('At due time', 0),
  min5('5 min before', 5),
  min15('15 min before', 15),
  min30('30 min before', 30),
  hour1('1 hour before', 60),
  day1('1 day before', 1440);

  const TaskReminder(this.label, this.leadMinutes);

  final String label;

  /// Minutes before [Task.dueAt] to notify (null = no reminder, 0 = at due).
  final int? leadMinutes;

  bool get isEnabled => leadMinutes != null;

  /// Absolute fire time for a given due date, or null when disabled.
  DateTime? fireTimeFor(DateTime dueAt) => leadMinutes == null
      ? null
      : dueAt.subtract(Duration(minutes: leadMinutes!));

  static TaskReminder byName(String? name) =>
      values.firstWhere((TaskReminder r) => r.name == name,
          orElse: () => TaskReminder.none);
}

/// A single task in the planner.
@immutable
class Task {
  const Task({
    required this.id,
    required this.title,
    required this.category,
    required this.priority,
    required this.dueAt,
    this.description = '',
    this.estimatedMinutes,
    this.isDone = false,
    this.reminder = TaskReminder.none,
    this.actualSeconds = 0,
    this.completedAt,
  });

  final String id;
  final String title;
  final String description;
  final TaskCategory category;
  final TaskPriority priority;
  final DateTime dueAt;
  final int? estimatedMinutes;
  final bool isDone;
  final TaskReminder reminder;

  /// Total time tracked against this task, in seconds.
  final int actualSeconds;

  /// When the task was marked complete (null while open).
  final DateTime? completedAt;

  bool get isOverdue => !isDone && dueAt.isBefore(DateTime.now());

  /// When a reminder should fire (null if none or task is complete).
  DateTime? get reminderAt => isDone ? null : reminder.fireTimeFor(dueAt);

  int get plannedSeconds => (estimatedMinutes ?? 0) * 60;

  /// Tracked-vs-planned ratio (null when there's no estimate).
  double? get effortRatio =>
      plannedSeconds == 0 ? null : actualSeconds / plannedSeconds;

  Task copyWith({
    String? title,
    String? description,
    TaskCategory? category,
    TaskPriority? priority,
    DateTime? dueAt,
    int? estimatedMinutes,
    bool? isDone,
    TaskReminder? reminder,
    int? actualSeconds,
    DateTime? completedAt,
    bool clearCompletedAt = false,
  }) {
    return Task(
      id: id,
      title: title ?? this.title,
      description: description ?? this.description,
      category: category ?? this.category,
      priority: priority ?? this.priority,
      dueAt: dueAt ?? this.dueAt,
      estimatedMinutes: estimatedMinutes ?? this.estimatedMinutes,
      isDone: isDone ?? this.isDone,
      reminder: reminder ?? this.reminder,
      actualSeconds: actualSeconds ?? this.actualSeconds,
      completedAt: clearCompletedAt ? null : (completedAt ?? this.completedAt),
    );
  }
}

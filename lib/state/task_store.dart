import 'package:flutter/widgets.dart';

import '../data/task_repository.dart';
import '../models/focus_session.dart';
import '../models/task.dart';
import '../services/notification_service.dart';

/// Holds the working set of tasks + categories and persists changes through a
/// [TaskRepository]. The UI depends on this; swapping the repository (local ↔
/// Firestore) requires no widget changes.
///
/// Mutations are optimistic: the in-memory list updates immediately, then the
/// repository write happens in the background.
class TaskStore extends ChangeNotifier {
  TaskStore(
    this._repo, {
    this.notifications = const NoopNotificationService(),
  });

  final TaskRepository _repo;
  final NotificationService notifications;

  List<Task> _tasks = <Task>[];
  List<TaskCategory> _categories = List<TaskCategory>.of(TaskCategory.defaults);
  List<FocusSession> _sessions = <FocusSession>[];
  bool _loading = true;

  bool get isLoading => _loading;

  /// Tasks sorted by completion, then due date.
  List<Task> get tasks {
    final List<Task> sorted = List<Task>.of(_tasks)
      ..sort((Task a, Task b) {
        if (a.isDone != b.isDone) return a.isDone ? 1 : -1;
        return a.dueAt.compareTo(b.dueAt);
      });
    return List<Task>.unmodifiable(sorted);
  }

  List<TaskCategory> get categories => List<TaskCategory>.unmodifiable(_categories);

  List<FocusSession> get sessions => List<FocusSession>.unmodifiable(_sessions);

  int get openCount => _tasks.where((Task t) => !t.isDone).length;
  int get overdueCount => _tasks.where((Task t) => t.isOverdue).length;

  Task? taskById(String id) {
    for (final Task t in _tasks) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Loads initial data from the repository. Safe to call once after creation.
  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      final List<TaskCategory> cats = await _repo.loadCategories();
      final List<Task> tasks = await _repo.loadTasks();
      final List<FocusSession> sessions = await _repo.loadSessions();
      // Copy into modifiable lists — repositories may return const/unmodifiable.
      _categories = List<TaskCategory>.of(cats);
      _tasks = List<Task>.of(tasks);
      _sessions = List<FocusSession>.of(sessions);
      // (Re)schedule reminders for everything loaded.
      for (final Task t in _tasks) {
        notifications.scheduleReminder(t);
      }
    } catch (e) {
      debugPrint('TaskStore.load failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ---- Mutations (optimistic + persisted) -----------------------------------
  void addTask(Task task) {
    _tasks.add(task);
    notifyListeners();
    _repo.saveTask(task);
    notifications.scheduleReminder(task);
  }

  void updateTask(Task task) {
    final int i = _tasks.indexWhere((Task t) => t.id == task.id);
    if (i == -1) return;
    _tasks[i] = task;
    notifyListeners();
    _repo.saveTask(task);
    notifications.scheduleReminder(task); // reschedules / clears as needed
  }

  void deleteTask(String id) {
    _tasks.removeWhere((Task t) => t.id == id);
    notifyListeners();
    _repo.deleteTask(id);
    notifications.cancelReminder(id);
  }

  /// Re-inserts a previously removed task (used for undo).
  void restoreTask(Task task) {
    _tasks.add(task);
    notifyListeners();
    _repo.saveTask(task);
    notifications.scheduleReminder(task);
  }

  void toggleDone(String id) {
    final int i = _tasks.indexWhere((Task t) => t.id == id);
    if (i == -1) return;
    final bool nowDone = !_tasks[i].isDone;
    final Task updated = nowDone
        ? _tasks[i].copyWith(isDone: true, completedAt: DateTime.now())
        : _tasks[i].copyWith(isDone: false, clearCompletedAt: true);
    _tasks[i] = updated;
    notifyListeners();
    _repo.saveTask(updated);
    // Completed tasks have no reminder; scheduleReminder cancels + skips.
    notifications.scheduleReminder(updated);
  }

  /// Records a finished work segment and bumps the task's tracked time.
  void addSession(FocusSession session) {
    _sessions.add(session);
    final int i = _tasks.indexWhere((Task t) => t.id == session.taskId);
    if (i != -1) {
      _tasks[i] =
          _tasks[i].copyWith(actualSeconds: _tasks[i].actualSeconds + session.seconds);
      _repo.saveTask(_tasks[i]);
    }
    notifyListeners();
    _repo.saveSession(session);
  }

  /// Adds a custom category if its id isn't already present, returning the
  /// stored instance.
  TaskCategory addCategory(TaskCategory category) {
    final int existing =
        _categories.indexWhere((TaskCategory c) => c.id == category.id);
    if (existing != -1) return _categories[existing];
    _categories.add(category);
    notifyListeners();
    _repo.saveCategory(category);
    return category;
  }
}

/// Exposes a [TaskStore] to the widget tree and rebuilds dependents on change.
class TaskScope extends InheritedNotifier<TaskStore> {
  const TaskScope({
    super.key,
    required TaskStore store,
    required super.child,
  }) : super(notifier: store);

  static TaskStore of(BuildContext context) {
    final TaskScope? scope =
        context.dependOnInheritedWidgetOfExactType<TaskScope>();
    assert(scope?.notifier != null, 'No TaskScope found in context');
    return scope!.notifier!;
  }
}

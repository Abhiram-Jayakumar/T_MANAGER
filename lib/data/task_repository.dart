import '../models/focus_session.dart';
import '../models/task.dart';

/// Persistence contract for tasks, categories and focus sessions.
///
/// The UI/state layer depends only on this interface; concrete implementations
/// ([LocalTaskRepository], [FirestoreTaskRepository]) are chosen at startup
/// based on [AppConfig].
abstract interface class TaskRepository {
  Future<List<Task>> loadTasks();
  Future<void> saveTask(Task task);
  Future<void> deleteTask(String id);

  Future<List<TaskCategory>> loadCategories();
  Future<void> saveCategory(TaskCategory category);

  Future<List<FocusSession>> loadSessions();
  Future<void> saveSession(FocusSession session);
}

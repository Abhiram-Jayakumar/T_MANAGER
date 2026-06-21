import '../models/focus_session.dart';
import '../models/task.dart';
import 'sample_data.dart';
import 'task_repository.dart';

/// In-memory repository for local development.
///
/// The authoritative working copy lives in [TaskStore]; this just provides the
/// initial seed and accepts writes as no-ops (nothing to persist in-process).
class LocalTaskRepository implements TaskRepository {
  @override
  Future<List<Task>> loadTasks() async => SampleData.tasks();

  @override
  Future<void> saveTask(Task task) async {}

  @override
  Future<void> deleteTask(String id) async {}

  @override
  Future<List<TaskCategory>> loadCategories() async => TaskCategory.defaults;

  @override
  Future<void> saveCategory(TaskCategory category) async {}

  @override
  Future<List<FocusSession>> loadSessions() async => SampleData.sessions();

  @override
  Future<void> saveSession(FocusSession session) async {}
}

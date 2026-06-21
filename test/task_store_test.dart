import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/data/task_repository.dart';
import 'package:t_manager/models/focus_session.dart';
import 'package:t_manager/models/task.dart';
import 'package:t_manager/state/task_store.dart';
import 'package:t_manager/theme/app_colors.dart';

Task _task(String id, {bool done = false, DateTime? due}) => Task(
      id: id,
      title: 'Task $id',
      category: TaskCategory.work,
      priority: TaskPriority.medium,
      dueAt: due ?? DateTime.now().add(const Duration(hours: 1)),
      isDone: done,
    );

/// Records writes so persistence can be asserted.
class FakeTaskRepository implements TaskRepository {
  FakeTaskRepository({this.seed = const <Task>[]});

  final List<Task> seed;
  final List<Task> saved = <Task>[];
  final List<String> deleted = <String>[];
  final List<TaskCategory> savedCategories = <TaskCategory>[];

  @override
  Future<List<Task>> loadTasks() async => List<Task>.of(seed);

  @override
  Future<List<TaskCategory>> loadCategories() async => TaskCategory.defaults;

  @override
  Future<void> saveTask(Task task) async => saved.add(task);

  @override
  Future<void> deleteTask(String id) async => deleted.add(id);

  @override
  Future<void> saveCategory(TaskCategory category) async =>
      savedCategories.add(category);

  final List<FocusSession> savedSessions = <FocusSession>[];

  @override
  Future<List<FocusSession>> loadSessions() async => <FocusSession>[];

  @override
  Future<void> saveSession(FocusSession session) async =>
      savedSessions.add(session);
}

Future<TaskStore> _loadedStore(FakeTaskRepository repo) async {
  final TaskStore store = TaskStore(repo);
  await store.load();
  return store;
}

void main() {
  group('TaskStore', () {
    test('load populates from the repository', () async {
      final TaskStore store =
          await _loadedStore(FakeTaskRepository(seed: <Task>[_task('a')]));
      expect(store.isLoading, isFalse);
      expect(store.tasks.length, 1);
    });

    test('add / update / delete / restore persist through the repo', () async {
      final FakeTaskRepository repo = FakeTaskRepository();
      final TaskStore store = await _loadedStore(repo);

      store.addTask(_task('a'));
      expect(store.tasks.length, 1);
      expect(repo.saved.single.id, 'a');

      store.updateTask(store.tasks.first.copyWith(title: 'Renamed'));
      expect(store.tasks.first.title, 'Renamed');

      final Task removed = store.tasks.first;
      store.deleteTask(removed.id);
      expect(store.tasks, isEmpty);
      expect(repo.deleted, contains('a'));

      store.restoreTask(removed);
      expect(store.tasks.length, 1);
    });

    test('toggleDone flips completion and sorts done to the end', () async {
      final DateTime now = DateTime.now();
      final TaskStore store = await _loadedStore(FakeTaskRepository(seed: <Task>[
        _task('a', due: now.add(const Duration(hours: 1))),
        _task('b', due: now.add(const Duration(hours: 2))),
      ]));

      store.toggleDone('a');
      expect(store.openCount, 1);
      expect(store.tasks.last.id, 'a');
      expect(store.tasks.last.isDone, isTrue);
    });

    test('overdueCount counts only past, incomplete tasks', () async {
      final DateTime now = DateTime.now();
      final TaskStore store = await _loadedStore(FakeTaskRepository(seed: <Task>[
        _task('past', due: now.subtract(const Duration(hours: 1))),
        _task('future', due: now.add(const Duration(hours: 1))),
        _task('pastDone',
            done: true, due: now.subtract(const Duration(hours: 2))),
      ]));
      expect(store.overdueCount, 1);
    });

    test('addCategory ignores duplicate ids and persists new ones', () async {
      final FakeTaskRepository repo = FakeTaskRepository();
      final TaskStore store = await _loadedStore(repo);
      final int baseline = store.categories.length;
      const TaskCategory custom = TaskCategory(
        id: 'custom_x',
        label: 'Side project',
        icon: Icons.code_rounded,
        color: AppColors.brand,
        tint: Color(0xFFEDE8FF),
      );
      store.addCategory(custom);
      store.addCategory(custom);
      expect(store.categories.length, baseline + 1);
      expect(repo.savedCategories.length, 1);
    });
  });
}

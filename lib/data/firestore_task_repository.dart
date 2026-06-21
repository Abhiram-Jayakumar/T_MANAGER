import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/material.dart';

import '../models/focus_session.dart';
import '../models/task.dart';
import '../utils/category_icons.dart';
import 'task_repository.dart';

/// Cloud Firestore implementation, scoped to a single user.
///
/// Layout:
///   users/{uid}/tasks/{taskId}
///   users/{uid}/categories/{categoryId}   (custom categories only)
class FirestoreTaskRepository implements TaskRepository {
  FirestoreTaskRepository({required this.userId, FirebaseFirestore? firestore})
      : _injected = firestore;

  final String userId;
  final FirebaseFirestore? _injected;

  // Resolved lazily so merely constructing the repository never touches
  // FirebaseFirestore.instance (which throws before Firebase.initializeApp).
  FirebaseFirestore get _db => _injected ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _tasks =>
      _db.collection('users').doc(userId).collection('tasks');

  CollectionReference<Map<String, dynamic>> get _categories =>
      _db.collection('users').doc(userId).collection('categories');

  CollectionReference<Map<String, dynamic>> get _sessions =>
      _db.collection('users').doc(userId).collection('sessions');

  // ---- Categories -----------------------------------------------------------
  @override
  Future<List<TaskCategory>> loadCategories() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _categories.get();
    final List<TaskCategory> custom = snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            _categoryFromDoc(d.id, d.data()))
        .toList();
    // Built-ins first, then user-created ones.
    return <TaskCategory>[...TaskCategory.defaults, ...custom];
  }

  @override
  Future<void> saveCategory(TaskCategory category) async {
    await _categories.doc(category.id).set(<String, dynamic>{
      'label': category.label,
      'iconIndex': CategoryIcons.indexOf(category.icon),
      'color': category.color.toARGB32(),
      'tint': category.tint.toARGB32(),
    });
  }

  TaskCategory _categoryFromDoc(String id, Map<String, dynamic> data) {
    return TaskCategory(
      id: id,
      label: (data['label'] as String?) ?? 'Category',
      icon: CategoryIcons.fromIndex((data['iconIndex'] as num?)?.toInt() ?? 0),
      color: Color((data['color'] as num?)?.toInt() ?? 0xFF7C5CFC),
      tint: Color((data['tint'] as num?)?.toInt() ?? 0xFFEDE8FF),
    );
  }

  // ---- Tasks ----------------------------------------------------------------
  @override
  Future<List<Task>> loadTasks() async {
    // Resolve category ids against the full category set.
    final List<TaskCategory> categories = await loadCategories();
    final Map<String, TaskCategory> byId = <String, TaskCategory>{
      for (final TaskCategory c in categories) c.id: c,
    };

    final QuerySnapshot<Map<String, dynamic>> snap =
        await _tasks.orderBy('dueAt').get();
    return snap.docs
        .map((QueryDocumentSnapshot<Map<String, dynamic>> d) =>
            _taskFromDoc(d.id, d.data(), byId))
        .toList();
  }

  @override
  Future<void> saveTask(Task task) async {
    await _tasks.doc(task.id).set(<String, dynamic>{
      'title': task.title,
      'description': task.description,
      'categoryId': task.category.id,
      'priority': task.priority.name,
      'dueAt': Timestamp.fromDate(task.dueAt),
      'estimatedMinutes': task.estimatedMinutes,
      'isDone': task.isDone,
      'reminder': task.reminder.name,
      'actualSeconds': task.actualSeconds,
      'completedAt':
          task.completedAt == null ? null : Timestamp.fromDate(task.completedAt!),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> deleteTask(String id) => _tasks.doc(id).delete();

  Task _taskFromDoc(
    String id,
    Map<String, dynamic> data,
    Map<String, TaskCategory> categories,
  ) {
    final String categoryId = (data['categoryId'] as String?) ?? 'personal';
    final String priorityName = (data['priority'] as String?) ?? 'medium';
    return Task(
      id: id,
      title: (data['title'] as String?) ?? '',
      description: (data['description'] as String?) ?? '',
      category: categories[categoryId] ?? TaskCategory.personal,
      priority: TaskPriority.values.asNameMap()[priorityName] ?? TaskPriority.medium,
      dueAt: (data['dueAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      estimatedMinutes: (data['estimatedMinutes'] as num?)?.toInt(),
      isDone: (data['isDone'] as bool?) ?? false,
      reminder: TaskReminder.byName(data['reminder'] as String?),
      actualSeconds: (data['actualSeconds'] as num?)?.toInt() ?? 0,
      completedAt: (data['completedAt'] as Timestamp?)?.toDate(),
    );
  }

  // ---- Sessions -------------------------------------------------------------
  @override
  Future<List<FocusSession>> loadSessions() async {
    // Last ~30 days is plenty for the dashboard's weekly/monthly views.
    final DateTime since = DateTime.now().subtract(const Duration(days: 31));
    final QuerySnapshot<Map<String, dynamic>> snap = await _sessions
        .where('startedAt', isGreaterThanOrEqualTo: Timestamp.fromDate(since))
        .get();
    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
      final Map<String, dynamic> data = d.data();
      return FocusSession(
        id: d.id,
        taskId: (data['taskId'] as String?) ?? '',
        startedAt: (data['startedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
        seconds: (data['seconds'] as num?)?.toInt() ?? 0,
      );
    }).toList();
  }

  @override
  Future<void> saveSession(FocusSession session) async {
    await _sessions.doc(session.id).set(<String, dynamic>{
      'taskId': session.taskId,
      'startedAt': Timestamp.fromDate(session.startedAt),
      'seconds': session.seconds,
    });
  }
}

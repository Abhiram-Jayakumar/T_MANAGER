import 'dart:async';

import '../models/task.dart';
import 'task_store.dart';

/// While the app is in the foreground, fires an alarm callback the moment an
/// open task's due time elapses — so the full-screen alarm shows even when a
/// background notification would be throttled.
///
/// It only ever arms a timer for *future* due times, so opening the app with
/// already-overdue tasks does not trigger a barrage of alarms.
class AlarmWatcher {
  AlarmWatcher(this._store, this._onAlarm) {
    _store.addListener(_reschedule);
    _reschedule();
  }

  final TaskStore _store;
  final void Function(String taskId) _onAlarm;
  Timer? _timer;

  void _reschedule() {
    _timer?.cancel();
    final DateTime now = DateTime.now();

    Task? soonest;
    for (final Task t in _store.tasks) {
      if (t.isDone || !t.dueAt.isAfter(now)) continue;
      if (soonest == null || t.dueAt.isBefore(soonest.dueAt)) soonest = t;
    }
    if (soonest == null) return;

    final String id = soonest.id;
    // Small cushion so the task is firmly past-due when the timer fires.
    final Duration wait =
        soonest.dueAt.difference(now) + const Duration(milliseconds: 500);
    _timer = Timer(wait, () {
      final Task? t = _store.taskById(id);
      if (t != null && !t.isDone && !t.dueAt.isAfter(DateTime.now())) {
        _onAlarm(id);
      }
      _reschedule();
    });
  }

  void dispose() {
    _timer?.cancel();
    _store.removeListener(_reschedule);
  }
}

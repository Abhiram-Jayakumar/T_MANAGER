import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/focus_session.dart';
import '../models/task.dart';
import 'task_store.dart';

/// Drives the live task timer (start / pause / resume / stop).
///
/// Persistence is delegated to [TaskStore]: each start→pause or start→stop
/// segment is written as a [FocusSession] (which also bumps the task's tracked
/// total). The controller only holds the ephemeral "currently running" state.
class TimerController extends ChangeNotifier {
  TimerController(this._store);

  final TaskStore _store;

  String? _activeTaskId;
  bool _running = false;
  DateTime? _segmentStart;
  Timer? _ticker;

  String? get activeTaskId => _activeTaskId;
  bool get isRunning => _running;
  bool get hasActive => _activeTaskId != null;

  Task? get activeTask =>
      _activeTaskId == null ? null : _store.taskById(_activeTaskId!);

  /// Live elapsed time = the task's persisted total + the current open segment.
  Duration get elapsed {
    final Task? task = activeTask;
    final int base = task?.actualSeconds ?? 0;
    final int open = (_running && _segmentStart != null)
        ? DateTime.now().difference(_segmentStart!).inSeconds
        : 0;
    return Duration(seconds: base + open);
  }

  bool isActive(String taskId) => _activeTaskId == taskId;

  void start(Task task) {
    if (_activeTaskId != null && _activeTaskId != task.id) {
      _finalizeSegment(); // bank time on the previously active task
    }
    _activeTaskId = task.id;
    _segmentStart = DateTime.now();
    _running = true;
    _startTicker();
    notifyListeners();
  }

  void pause() {
    if (!_running) return;
    _finalizeSegment();
    _running = false;
    _stopTicker();
    notifyListeners();
  }

  void resume() {
    if (_running || _activeTaskId == null) return;
    _segmentStart = DateTime.now();
    _running = true;
    _startTicker();
    notifyListeners();
  }

  /// Stops and clears the active timer, banking any open segment.
  void stop() {
    if (_activeTaskId == null) return;
    _finalizeSegment();
    _activeTaskId = null;
    _segmentStart = null;
    _running = false;
    _stopTicker();
    notifyListeners();
  }

  /// Writes the open segment (if any meaningful length) as a focus session.
  void _finalizeSegment() {
    final DateTime? start = _segmentStart;
    final String? taskId = _activeTaskId;
    _segmentStart = null;
    if (start == null || taskId == null) return;
    final int seconds = DateTime.now().difference(start).inSeconds;
    if (seconds < 1) return;
    _store.addSession(FocusSession(
      id: 'sess_${DateTime.now().microsecondsSinceEpoch}',
      taskId: taskId,
      startedAt: start,
      seconds: seconds,
    ));
  }

  void _startTicker() {
    _ticker?.cancel();
    _ticker = Timer.periodic(const Duration(seconds: 1), (_) => notifyListeners());
  }

  void _stopTicker() {
    _ticker?.cancel();
    _ticker = null;
  }

  @override
  void dispose() {
    _stopTicker();
    super.dispose();
  }
}

/// Exposes a [TimerController] to the widget tree.
class TimerScope extends InheritedNotifier<TimerController> {
  const TimerScope({
    super.key,
    required TimerController controller,
    required super.child,
  }) : super(notifier: controller);

  /// Set [listen] to false to read the controller without rebuilding on every
  /// one-second tick (callers then wrap just the live parts in a
  /// [ListenableBuilder]).
  static TimerController of(BuildContext context, {bool listen = true}) {
    final TimerScope? scope = listen
        ? context.dependOnInheritedWidgetOfExactType<TimerScope>()
        : context.getInheritedWidgetOfExactType<TimerScope>();
    assert(scope?.notifier != null, 'No TimerScope found in context');
    return scope!.notifier!;
  }
}

import 'dart:async';

import 'package:flutter/widgets.dart';

import '../models/blockable_app.dart';
import '../models/focus_session.dart';
import '../models/task.dart';
import '../services/app_blocker.dart';
import 'task_store.dart';

/// Drives a Deep Work focus session: a countdown for a chosen duration, with an
/// optional linked task and a set of "blocked" apps. On completion it logs a
/// [FocusSession] to the [TaskStore] so the time feeds productivity stats.
class FocusController extends ChangeNotifier {
  FocusController(this._store);

  final TaskStore _store;

  bool _active = false;
  bool _running = false;
  DateTime? _segmentStart;
  int _accumulated = 0; // seconds banked while paused
  int _plannedMinutes = 25;
  Task? _task;
  Set<String> _blockedApps = <String>{};

  bool get isActive => _active;
  bool get isRunning => _running;
  int get plannedMinutes => _plannedMinutes;
  Task? get task => _task;
  Set<String> get blockedApps => _blockedApps;
  int get blockedCount => _blockedApps.length;

  Timer? _ticker;

  int get elapsedSeconds {
    final int open = (_running && _segmentStart != null)
        ? DateTime.now().difference(_segmentStart!).inSeconds
        : 0;
    return _accumulated + open;
  }

  int get remainingSeconds =>
      (_plannedMinutes * 60 - elapsedSeconds).clamp(0, 1 << 31);

  double get progress {
    final int total = _plannedMinutes * 60;
    if (total == 0) return 0;
    return (elapsedSeconds / total).clamp(0, 1).toDouble();
  }

  void start({
    Task? task,
    required int minutes,
    required Set<String> blockedApps,
  }) {
    _task = task;
    _plannedMinutes = minutes;
    _blockedApps = blockedApps;
    _accumulated = 0;
    _segmentStart = DateTime.now();
    _active = true;
    _running = true;
    _startTicker();
    // Kick off native enforcement for the chosen apps (Android only; a no-op
    // elsewhere or when nothing is selected). Permissions are checked in the UI
    // before we get here.
    final List<String> packages = BlockableApp.packagesFor(blockedApps);
    if (packages.isNotEmpty) {
      AppBlocker.start(
        packages,
        DateTime.now().add(Duration(minutes: minutes)),
      );
    }
    notifyListeners();
  }

  void pause() {
    if (!_running) return;
    _accumulated = elapsedSeconds;
    _segmentStart = null;
    _running = false;
    _stopTicker();
    notifyListeners();
  }

  void resume() {
    if (_running || !_active) return;
    _segmentStart = DateTime.now();
    _running = true;
    _startTicker();
    notifyListeners();
  }

  /// Ends the session, banking the elapsed time as a focus session. Returns the
  /// number of focused minutes (for a completion message).
  int end() {
    final int seconds = elapsedSeconds;
    if (seconds >= 1) {
      _store.addSession(FocusSession(
        id: 'focus_${DateTime.now().microsecondsSinceEpoch}',
        taskId: _task?.id ?? 'focus',
        startedAt: DateTime.now().subtract(Duration(seconds: seconds)),
        seconds: seconds,
      ));
    }
    _reset();
    notifyListeners();
    return seconds ~/ 60;
  }

  void _reset() {
    _active = false;
    _running = false;
    _segmentStart = null;
    _accumulated = 0;
    _task = null;
    _blockedApps = <String>{};
    _stopTicker();
    // Tear down native blocking when the session ends.
    AppBlocker.stop();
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

/// Exposes a [FocusController] to the widget tree. Named to avoid clashing with
/// Flutter's built-in `FocusScope`.
class FocusModeScope extends InheritedNotifier<FocusController> {
  const FocusModeScope({
    super.key,
    required FocusController controller,
    required super.child,
  }) : super(notifier: controller);

  static FocusController of(BuildContext context) {
    final FocusModeScope? scope =
        context.dependOnInheritedWidgetOfExactType<FocusModeScope>();
    assert(scope?.notifier != null, 'No FocusModeScope found in context');
    return scope!.notifier!;
  }
}

/// A single tracked work segment (one start→pause or start→stop) against a task.
///
/// Sessions are the source of truth for time-based analytics (daily focus
/// minutes, weekly trends) because they carry a timestamp, unlike the cumulative
/// total stored on the task.
class FocusSession {
  const FocusSession({
    required this.id,
    required this.taskId,
    required this.startedAt,
    required this.seconds,
  });

  final String id;
  final String taskId;
  final DateTime startedAt;
  final int seconds;

  int get minutes => seconds ~/ 60;
}

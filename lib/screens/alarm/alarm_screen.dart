import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../models/task.dart';
import '../../state/task_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/formatters.dart';

/// Full-screen "time is up" alarm. Loops the ringtone and offers Dismiss,
/// Snooze and Mark-done. Pushed by [routeToAlarm] (from a background alarm
/// notification tap) or by the in-app [AlarmWatcher] when a due time elapses.
class AlarmScreen extends StatefulWidget {
  const AlarmScreen({super.key, required this.taskId});

  final String taskId;

  static Route<void> route(String taskId) => MaterialPageRoute<void>(
        builder: (_) => AlarmScreen(taskId: taskId),
        fullscreenDialog: true,
      );

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  final AudioPlayer _player = AudioPlayer();

  @override
  void initState() {
    super.initState();
    _startAlarm();
  }

  Future<void> _startAlarm() async {
    try {
      await _player.setReleaseMode(ReleaseMode.loop);
      await _player.setVolume(1);
      await _player.play(AssetSource('sounds/alarm_sound.mp3'));
    } catch (_) {
      // Audio is best-effort; the screen + (background) notification still show.
    }
    HapticFeedback.heavyImpact();
  }

  /// Stops the in-app ringtone player and closes the screen. Callers that don't
  /// otherwise reschedule/clear the task's notification (i.e. Dismiss) must also
  /// silence the insistent system alarm notification — see [_dismiss].
  Future<void> _stopAndClose() async {
    try {
      await _player.stop();
    } catch (_) {}
    if (mounted) Navigator.of(context).pop();
  }

  /// Dismiss: silence everything without changing the task. Stopping the in-app
  /// player alone leaves the FLAG_INSISTENT notification looping the ringtone,
  /// so we cancel that notification explicitly here.
  void _dismiss() {
    TaskScope.of(context).notifications.cancelReminder(widget.taskId);
    _stopAndClose();
  }

  void _snooze() {
    final TaskStore store = TaskScope.of(context);
    final Task? task = store.taskById(widget.taskId);
    // Cancel the currently-ringing alarm notification, then reschedule for the
    // snoozed time (updateTask -> scheduleReminder re-arms the future alarm).
    store.notifications.cancelReminder(widget.taskId);
    if (task != null) {
      store.updateTask(
        task.copyWith(dueAt: DateTime.now().add(const Duration(minutes: 10))),
      );
    }
    _stopAndClose();
  }

  void _markDone() {
    final TaskStore store = TaskScope.of(context);
    final Task? task = store.taskById(widget.taskId);
    // Belt-and-suspenders: cancel the active alarm even if the task is already
    // done (toggleDone would otherwise be skipped and leave it ringing).
    store.notifications.cancelReminder(widget.taskId);
    if (task != null && !task.isDone) store.toggleDone(task.id);
    _stopAndClose();
  }

  @override
  void dispose() {
    _player.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final Task? task = TaskScope.of(context).taskById(widget.taskId);
    final String title = task?.title ?? 'Task due';
    final DateTime due = task?.dueAt ?? DateTime.now();

    return PopScope(
      canPop: false, // force an explicit choice so the ringtone always stops
      child: Scaffold(
        backgroundColor: AppColors.inkStatic,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.all(AppSpacing.xl),
            child: Column(
              children: <Widget>[
                const Spacer(),
                _PulsingBell(),
                const SizedBox(height: AppSpacing.xl),
                Text("TIME'S UP",
                    style: text.labelLarge?.copyWith(
                      color: AppColors.onInkStatic.withValues(alpha: 0.6),
                      letterSpacing: 3,
                    )),
                const SizedBox(height: AppSpacing.sm),
                Text(
                  title,
                  textAlign: TextAlign.center,
                  maxLines: 3,
                  overflow: TextOverflow.ellipsis,
                  style: text.displaySmall?.copyWith(
                    color: AppColors.onInkStatic,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: AppSpacing.xs),
                Text(
                  'Was due at ${Formatters.shortDate(due)} · '
                  '${TimeOfDay.fromDateTime(due).format(context)}',
                  style: text.bodyMedium?.copyWith(
                    color: AppColors.onInkStatic.withValues(alpha: 0.7),
                  ),
                ),
                const Spacer(),
                // Primary: stop the alarm.
                SizedBox(
                  width: double.infinity,
                  child: FilledButton(
                    onPressed: _dismiss,
                    style: FilledButton.styleFrom(
                      backgroundColor: AppColors.onInkStatic,
                      foregroundColor: AppColors.inkStatic,
                      padding:
                          const EdgeInsets.symmetric(vertical: AppSpacing.md),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(AppRadius.pill),
                      ),
                    ),
                    child: const Text('Dismiss'),
                  ),
                ),
                const SizedBox(height: AppSpacing.sm),
                Row(
                  children: <Widget>[
                    Expanded(
                      child: _SecondaryButton(
                        icon: Icons.snooze_rounded,
                        label: 'Snooze 10 min',
                        onPressed: _snooze,
                      ),
                    ),
                    const SizedBox(width: AppSpacing.sm),
                    Expanded(
                      child: _SecondaryButton(
                        icon: Icons.check_rounded,
                        label: 'Mark done',
                        onPressed: _markDone,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _SecondaryButton extends StatelessWidget {
  const _SecondaryButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });

  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 18),
      label: Text(label, overflow: TextOverflow.ellipsis),
      style: OutlinedButton.styleFrom(
        foregroundColor: AppColors.onInkStatic,
        side: BorderSide(color: AppColors.onInkStatic.withValues(alpha: 0.4)),
        padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.pill),
        ),
      ),
    );
  }
}

/// A gently pulsing alarm bell to draw the eye.
class _PulsingBell extends StatefulWidget {
  @override
  State<_PulsingBell> createState() => _PulsingBellState();
}

class _PulsingBellState extends State<_PulsingBell>
    with SingleTickerProviderStateMixin {
  late final AnimationController _c = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  )..repeat(reverse: true);

  @override
  void dispose() {
    _c.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ScaleTransition(
      scale: Tween<double>(begin: 0.92, end: 1.08).animate(
        CurvedAnimation(parent: _c, curve: Curves.easeInOut),
      ),
      child: Container(
        width: 110,
        height: 110,
        decoration: BoxDecoration(
          color: AppColors.brand.withValues(alpha: 0.18),
          shape: BoxShape.circle,
        ),
        child: const Icon(Icons.alarm_rounded,
            size: 56, color: Color(0xFFC9B8FF)),
      ),
    );
  }
}

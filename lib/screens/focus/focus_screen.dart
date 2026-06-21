import 'dart:io';

import 'package:flutter/material.dart';

import '../../models/blockable_app.dart';
import '../../models/task.dart';
import '../../services/app_blocker.dart';
import '../../state/focus_controller.dart';
import '../../state/prefs_store.dart';
import '../../state/task_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../../widgets/select_chip.dart';

/// The Focus tab — Deep Work mode (Phase 6). Set up a session (duration, task,
/// apps to block) then run a full-screen countdown.
class FocusScreen extends StatefulWidget {
  const FocusScreen({super.key});

  @override
  State<FocusScreen> createState() => _FocusScreenState();
}

class _FocusScreenState extends State<FocusScreen> with WidgetsBindingObserver {
  static const List<int> _durations = <int>[15, 25, 45, 60, 90];

  String? _taskId; // transient: not worth persisting

  bool _accessibilityGranted = false;
  bool _overlayGranted = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refreshPermissions();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check after the user returns from a system settings page.
    if (state == AppLifecycleState.resumed) _refreshPermissions();
  }

  Future<void> _refreshPermissions() async {
    if (!Platform.isAndroid) return;
    final bool accessibility = await AppBlocker.hasAccessibility();
    final bool overlay = await AppBlocker.hasOverlayPermission();
    if (!mounted) return;
    if (accessibility != _accessibilityGranted || overlay != _overlayGranted) {
      setState(() {
        _accessibilityGranted = accessibility;
        _overlayGranted = overlay;
      });
    }
  }

  /// Starts a focus session. When apps are selected for blocking, first makes
  /// sure the native permissions are granted (prompting if not).
  Future<void> _startSession(
    FocusController focus,
    Task? task,
    int minutes,
    Set<String> blocked,
  ) async {
    if (blocked.isNotEmpty && !await AppBlocker.canEnforce()) {
      if (!mounted) return;
      final bool proceed = await _promptForPermissions() ?? false;
      if (!proceed) return;
    }
    focus.start(
      task: task,
      minutes: minutes,
      blockedApps: Set<String>.of(blocked),
    );
  }

  /// Inline status for the two permissions blocking needs, each with a "Grant"
  /// shortcut. Auto-refreshes when the user returns from the settings page.
  Widget _permissionStatus(TextTheme text) {
    // Accessibility is required; the overlay is an optional "cover screen".
    if (_accessibilityGranted) {
      return Row(
        children: <Widget>[
          const Icon(Icons.verified_user_rounded,
              size: 16, color: AppColors.success),
          const SizedBox(width: AppSpacing.xs),
          Expanded(
            child: Text(
              _overlayGranted
                  ? 'Blocking is ready'
                  : 'Blocking is ready (add overlay for a focus screen)',
              style: text.labelSmall,
            ),
          ),
          if (!_overlayGranted)
            TextButton(
              onPressed: () => AppBlocker.openOverlaySettings(),
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: const Text('Overlay'),
            ),
        ],
      );
    }
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Text('Turn on app blocking (like Focus mode):', style: text.labelSmall),
        const SizedBox(height: AppSpacing.xs),
        _PermissionRow(
          label: 'Accessibility — T-Manager app blocking',
          granted: _accessibilityGranted,
          onGrant: () => AppBlocker.openAccessibilitySettings(),
        ),
        _PermissionRow(
          label: 'Display over other apps (optional)',
          granted: _overlayGranted,
          onGrant: () => AppBlocker.openOverlaySettings(),
        ),
      ],
    );
  }

  /// Explains the two permissions blocking needs and links to their settings
  /// pages. Returns true if the user chose to start the session anyway.
  Future<bool?> _promptForPermissions() {
    return showDialog<bool>(
      context: context,
      builder: (BuildContext context) {
        return AlertDialog(
          title: const Text('Enable app blocking'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              const Text(
                'To block apps like system Focus mode, turn on the T-Manager '
                'accessibility service. Then come back and start your session.',
              ),
              const SizedBox(height: AppSpacing.md),
              TextButton.icon(
                icon: const Icon(Icons.accessibility_new_rounded),
                label: const Text('Open Accessibility settings'),
                onPressed: () => AppBlocker.openAccessibilitySettings(),
              ),
              TextButton.icon(
                icon: const Icon(Icons.layers_outlined),
                label: const Text('Display over other apps (optional)'),
                onPressed: () => AppBlocker.openOverlaySettings(),
              ),
            ],
          ),
          actions: <Widget>[
            TextButton(
              onPressed: () => Navigator.of(context).pop(false),
              child: const Text('Cancel'),
            ),
            TextButton(
              onPressed: () => Navigator.of(context).pop(true),
              child: const Text('Start anyway'),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final FocusController focus = FocusModeScope.of(context);
    if (focus.isActive) {
      return _ActiveSession(controller: focus);
    }

    final TaskStore store = TaskScope.of(context);
    final PrefsStore prefs = PrefsScope.of(context);
    final int minutes = prefs.focusMinutes;
    final Set<String> blocked = prefs.blockedApps;
    final List<Task> openTasks =
        store.tasks.where((Task t) => !t.isDone).toList();
    final TextTheme text = Theme.of(context).textTheme;

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenX, AppSpacing.lg, AppSpacing.screenX, AppSpacing.xxl),
        children: <Widget>[
          Text('Deep Work', style: text.headlineMedium),
          const SizedBox(height: 2),
          Text('Block out distractions and focus on one thing.',
              style: text.bodyMedium),
          const SizedBox(height: AppSpacing.lg),

          // Duration.
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SectionHeader(
                    icon: Icons.timer_outlined, title: 'Session length'),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final int m in _durations)
                      SelectChip(
                        label: '$m min',
                        selected: m == minutes,
                        onTap: () => prefs.setFocusMinutes(m),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Task (optional).
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                const SectionHeader(
                    icon: Icons.flag_outlined, title: 'Focus on'),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    SelectChip(
                      label: 'Freeform',
                      selected: _taskId == null,
                      onTap: () => setState(() => _taskId = null),
                    ),
                    for (final Task t in openTasks.take(6))
                      SelectChip(
                        label: t.title,
                        icon: t.category.icon,
                        color: t.category.color,
                        tint: t.category.tint,
                        selected: t.id == _taskId,
                        onTap: () => setState(() => _taskId = t.id),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          // Apps to block.
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                SectionHeader(
                  icon: Icons.block_rounded,
                  title: 'Block distractions',
                  actionLabel: '${blocked.length} on',
                  onAction: () {},
                ),
                const SizedBox(height: AppSpacing.md),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final BlockableApp app in BlockableApp.common)
                      SelectChip(
                        label: app.name,
                        icon: app.icon,
                        selected: blocked.contains(app.id),
                        onTap: () => prefs.toggleBlockedApp(app.id),
                      ),
                  ],
                ),
                const SizedBox(height: AppSpacing.sm),
                if (Platform.isAndroid)
                  _permissionStatus(text)
                else
                  Row(
                    children: <Widget>[
                      Icon(Icons.info_outline_rounded,
                          size: 14, color: AppColors.textTertiary),
                      const SizedBox(width: AppSpacing.xs),
                      Expanded(
                        child: Text(
                          'App blocking is only enforced on Android.',
                          style: text.labelSmall,
                        ),
                      ),
                    ],
                  ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          FilledButton(
            onPressed: () {
              final Task? task = _taskId == null
                  ? null
                  : openTasks.firstWhere((Task t) => t.id == _taskId);
              _startSession(focus, task, minutes, blocked);
            },
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: <Widget>[
                Icon(Icons.play_arrow_rounded, color: AppColors.onInk),
                const SizedBox(width: AppSpacing.xs),
                Text('Start $minutes-min focus'),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Active session (full-screen focus view)
// ---------------------------------------------------------------------------
class _ActiveSession extends StatelessWidget {
  const _ActiveSession({required this.controller});

  final FocusController controller;

  static const List<String> _quotes = <String>[
    'One task. Full attention.',
    'Deep work is a superpower.',
    'Distraction is the enemy of depth.',
    'Slow is smooth, smooth is fast.',
    'Protect your focus like it matters — it does.',
  ];

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final TextTheme text = Theme.of(context).textTheme;
        final bool done = controller.remainingSeconds == 0;
        final Duration remaining =
            Duration(seconds: controller.remainingSeconds);
        final String quote = _quotes[controller.plannedMinutes % _quotes.length];

        return Container(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
              colors: <Color>[AppColors.inkStatic, Color(0xFF2A2438)],
            ),
          ),
          child: SafeArea(
            child: Padding(
              padding: const EdgeInsets.all(AppSpacing.xl),
              child: Column(
                children: <Widget>[
                  Align(
                    alignment: Alignment.centerLeft,
                    child: Text(
                      controller.task?.title ?? 'Deep Work',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleMedium?.copyWith(color: AppColors.onInkStatic),
                    ),
                  ),
                  const Spacer(),
                  ProgressRing(
                    value: done ? 1 : controller.progress,
                    size: 240,
                    stroke: 12,
                    color: const Color(0xFFC9B8FF),
                    trackColor: AppColors.onInkStatic.withValues(alpha: 0.12),
                    center: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: <Widget>[
                        Text(
                          done ? 'Done!' : Formatters.stopwatch(remaining),
                          style: text.displaySmall?.copyWith(
                            color: AppColors.onInkStatic,
                            fontFeatures: const <FontFeature>[
                              FontFeature.tabularFigures()
                            ],
                          ),
                        ),
                        Text(
                          done ? 'Great session' : 'remaining',
                          style: text.labelMedium
                              ?.copyWith(color: AppColors.textTertiary),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: AppSpacing.xl),
                  Text(quote,
                      textAlign: TextAlign.center,
                      style: text.titleSmall
                          ?.copyWith(color: const Color(0xFFC9B8FF))),
                  const SizedBox(height: AppSpacing.sm),
                  if (controller.blockedCount > 0)
                    _BlockedPill(count: controller.blockedCount),
                  const Spacer(),
                  if (done)
                    _FinishButton(controller: controller)
                  else
                    Row(
                      children: <Widget>[
                        Expanded(
                          child: _SessionButton(
                            label: controller.isRunning ? 'Pause' : 'Resume',
                            icon: controller.isRunning
                                ? Icons.pause_rounded
                                : Icons.play_arrow_rounded,
                            filled: false,
                            onTap: () => controller.isRunning
                                ? controller.pause()
                                : controller.resume(),
                          ),
                        ),
                        const SizedBox(width: AppSpacing.sm),
                        Expanded(
                          child: _SessionButton(
                            label: 'End',
                            icon: Icons.stop_rounded,
                            filled: true,
                            onTap: () => _finish(context, controller),
                          ),
                        ),
                      ],
                    ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _finish(BuildContext context, FocusController controller) {
    final int minutes = controller.end();
    ScaffoldMessenger.of(context)
      ..clearSnackBars()
      ..showSnackBar(SnackBar(
        content: Text(minutes > 0
            ? 'Logged $minutes min of deep work 🎯'
            : 'Focus session ended'),
      ));
  }
}

class _PermissionRow extends StatelessWidget {
  const _PermissionRow({
    required this.label,
    required this.granted,
    required this.onGrant,
  });

  final String label;
  final bool granted;
  final VoidCallback onGrant;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 2),
      child: Row(
        children: <Widget>[
          Icon(
            granted ? Icons.check_circle_rounded : Icons.radio_button_unchecked,
            size: 16,
            color: granted ? AppColors.success : AppColors.textTertiary,
          ),
          const SizedBox(width: AppSpacing.xs),
          Expanded(child: Text(label, style: text.bodySmall)),
          if (!granted)
            TextButton(
              onPressed: onGrant,
              style: TextButton.styleFrom(
                visualDensity: VisualDensity.compact,
                padding: const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
              ),
              child: const Text('Grant'),
            ),
        ],
      ),
    );
  }
}

class _BlockedPill extends StatelessWidget {
  const _BlockedPill({required this.count});
  final int count;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.sm, vertical: AppSpacing.xs),
      decoration: BoxDecoration(
        color: AppColors.onInkStatic.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(AppRadius.pill),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          const Icon(Icons.shield_outlined,
              size: 14, color: Color(0xFFC9B8FF)),
          const SizedBox(width: AppSpacing.xs),
          Text('$count apps blocked',
              style: Theme.of(context)
                  .textTheme
                  .labelSmall
                  ?.copyWith(color: AppColors.onInkStatic)),
        ],
      ),
    );
  }
}

class _SessionButton extends StatelessWidget {
  const _SessionButton({
    required this.label,
    required this.icon,
    required this.filled,
    required this.onTap,
  });

  final String label;
  final IconData icon;
  final bool filled;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final Color bg = filled ? AppColors.onInkStatic : AppColors.onInkStatic.withValues(alpha: 0.12);
    final Color fg = filled ? AppColors.inkStatic : AppColors.onInkStatic;
    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 16),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: <Widget>[
              Icon(icon, color: fg, size: 20),
              const SizedBox(width: AppSpacing.xs),
              Text(label,
                  style: Theme.of(context)
                      .textTheme
                      .labelLarge
                      ?.copyWith(color: fg)),
            ],
          ),
        ),
      ),
    );
  }
}

class _FinishButton extends StatelessWidget {
  const _FinishButton({required this.controller});
  final FocusController controller;

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: double.infinity,
      child: _SessionButton(
        label: 'Finish & log',
        icon: Icons.check_rounded,
        filled: true,
        onTap: () {
          final int minutes = controller.end();
          ScaffoldMessenger.of(context)
            ..clearSnackBars()
            ..showSnackBar(SnackBar(
              content: Text('Logged $minutes min of deep work 🎯'),
            ));
        },
      ),
    );
  }
}

import 'package:flutter/material.dart';

import '../models/task.dart';
import '../state/timer_controller.dart';
import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';
import '../utils/formatters.dart';

/// Persistent bar shown above the bottom nav whenever a task timer is active.
/// Displays the live elapsed time and pause/resume + stop controls.
class ActiveTimerBar extends StatelessWidget {
  const ActiveTimerBar({super.key, required this.controller});

  final TimerController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final Task? task = controller.activeTask;
        if (task == null) return const SizedBox.shrink();

        final TextTheme text = Theme.of(context).textTheme;
        final bool running = controller.isRunning;

        return Container(
          margin: const EdgeInsets.fromLTRB(
              AppSpacing.sm, 0, AppSpacing.sm, AppSpacing.xs),
          padding: const EdgeInsets.symmetric(
              horizontal: AppSpacing.md, vertical: AppSpacing.xs),
          decoration: BoxDecoration(
            color: AppColors.inkStatic,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: Row(
            children: <Widget>[
              Container(
                width: 36,
                height: 36,
                decoration: BoxDecoration(
                  color: AppColors.onInkStatic.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: Icon(
                  running ? Icons.timelapse_rounded : Icons.pause_rounded,
                  color: const Color(0xFFC9B8FF),
                  size: 20,
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text(
                      task.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall?.copyWith(color: AppColors.onInkStatic),
                    ),
                    Text(
                      running ? 'Focusing' : 'Paused',
                      style: text.labelSmall?.copyWith(
                        color: running
                            ? const Color(0xFFC9B8FF)
                            : AppColors.textTertiary,
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                Formatters.stopwatch(controller.elapsed),
                style: text.titleMedium?.copyWith(
                  color: AppColors.onInkStatic,
                  fontFeatures: const <FontFeature>[FontFeature.tabularFigures()],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              _BarButton(
                icon: running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                onTap: running ? controller.pause : controller.resume,
              ),
              _BarButton(
                icon: Icons.stop_rounded,
                onTap: controller.stop,
              ),
            ],
          ),
        );
      },
    );
  }
}

class _BarButton extends StatelessWidget {
  const _BarButton({required this.icon, required this.onTap});

  final IconData icon;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return IconButton(
      onPressed: onTap,
      visualDensity: VisualDensity.compact,
      icon: Icon(icon, color: AppColors.onInkStatic),
    );
  }
}

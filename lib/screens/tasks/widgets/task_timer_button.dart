import 'package:flutter/material.dart';

import '../../../models/task.dart';
import '../../../state/timer_controller.dart';
import '../../../theme/app_colors.dart';

/// Round play / pause control shown on open task tiles. Reflects the live timer
/// state and toggles start / pause / resume for its task.
class TaskTimerButton extends StatelessWidget {
  const TaskTimerButton({
    super.key,
    required this.controller,
    required this.task,
  });

  final TimerController controller;
  final Task task;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (BuildContext context, _) {
        final bool active = controller.isActive(task.id);
        final bool running = active && controller.isRunning;

        return Semantics(
          button: true,
          label: running ? 'Pause timer' : 'Start timer',
          child: Material(
            color: running ? AppColors.brand : AppColors.brandTint,
            shape: const CircleBorder(),
            child: InkWell(
              customBorder: const CircleBorder(),
              onTap: () {
                if (!active) {
                  controller.start(task);
                } else if (running) {
                  controller.pause();
                } else {
                  controller.resume();
                }
              },
              child: SizedBox(
                width: 40,
                height: 40,
                child: Icon(
                  running ? Icons.pause_rounded : Icons.play_arrow_rounded,
                  color: running ? AppColors.onInkStatic : AppColors.brand,
                  size: 24,
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

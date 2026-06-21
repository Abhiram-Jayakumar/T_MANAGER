import 'package:flutter/material.dart';

import '../../../data/sample_data.dart';
import '../../../models/app_user.dart';
import '../../../models/task.dart';
import '../../../state/auth_scope.dart';
import '../../../state/task_store.dart';
import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import 'notifications_sheet.dart';

/// The lavender gradient header: workspace switcher, quick actions, search bar
/// and a time-aware greeting.
class HomeHeader extends StatelessWidget {
  const HomeHeader({super.key});

  String get _greeting {
    final int h = DateTime.now().hour;
    if (h < 12) return 'Good morning';
    if (h < 17) return 'Good afternoon';
    return 'Good evening';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AppUser? user = AuthScope.of(context).currentUser;
    final String name = user?.firstName ?? SampleData.userName;
    final String initials = user?.initials ?? SampleData.userInitials;
    final TaskStore tasks = TaskScope.of(context);
    final List<Task> allTasks = tasks.tasks;
    final int badge = notificationBadgeCount(allTasks);

    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenX,
        AppSpacing.sm,
        AppSpacing.screenX,
        AppSpacing.xs,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          // ---- Top bar ---------------------------------------------------
          Row(
            children: <Widget>[
              const _WorkspaceChip(),
              const Spacer(),
              _CircleIconButton(
                icon: Icons.notifications_none_rounded,
                onTap: () => showNotificationsSheet(context, allTasks),
                tooltip: 'Notifications',
                badgeCount: badge,
              ),
              const SizedBox(width: AppSpacing.sm),
              _AvatarButton(initials: initials),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          // ---- Search ----------------------------------------------------
          const _SearchBar(),
          const SizedBox(height: AppSpacing.xl),

          // ---- Greeting --------------------------------------------------
          Text('$_greeting,', style: text.titleMedium?.copyWith(
            color: AppColors.inkSoft,
          )),
          const SizedBox(height: 2),
          Text('$name 👋', style: text.displaySmall),
        ],
      ),
    );
  }
}

class _WorkspaceChip extends StatelessWidget {
  const _WorkspaceChip();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: <Widget>[
        Container(
          width: 44,
          height: 44,
          decoration: const BoxDecoration(
            color: AppColors.inkStatic,
            shape: BoxShape.circle,
          ),
          child: const Icon(Icons.bolt_rounded, color: AppColors.onInkStatic, size: 24),
        ),
        const SizedBox(width: AppSpacing.sm),
        Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Row(
              children: <Widget>[
                Text('T-Manager', style: text.titleMedium),
                const SizedBox(width: 2),
                Icon(Icons.keyboard_arrow_down_rounded,
                    size: 20, color: AppColors.textSecondary),
              ],
            ),
            Text(SampleData.workspaceName, style: text.bodySmall),
          ],
        ),
      ],
    );
  }
}

class _CircleIconButton extends StatelessWidget {
  const _CircleIconButton({
    required this.icon,
    required this.onTap,
    required this.tooltip,
    this.badgeCount = 0,
  });

  final IconData icon;
  final VoidCallback onTap;
  final String tooltip;
  final int badgeCount;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: tooltip,
      child: Stack(
        clipBehavior: Clip.none,
        children: <Widget>[
          Material(
            color: AppColors.surface.withValues(alpha: 0.7),
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onTap,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 44,
                height: 44,
                child: Icon(icon, size: 22, color: AppColors.textPrimary),
              ),
            ),
          ),
          if (badgeCount > 0)
            Positioned(
              right: -2,
              top: -2,
              child: Container(
                padding: const EdgeInsets.all(4),
                constraints: const BoxConstraints(minWidth: 20, minHeight: 20),
                decoration: BoxDecoration(
                  color: AppColors.badge,
                  shape: BoxShape.circle,
                  border: Border.all(color: AppColors.canvas, width: 2),
                ),
                child: Text(
                  '$badgeCount',
                  textAlign: TextAlign.center,
                  style: Theme.of(context).textTheme.labelSmall?.copyWith(
                        color: AppColors.onInk,
                        fontSize: 10,
                        height: 1,
                      ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _AvatarButton extends StatelessWidget {
  const _AvatarButton({required this.initials});

  final String initials;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 44,
      height: 44,
      alignment: Alignment.center,
      decoration: BoxDecoration(
        color: AppColors.surface,
        shape: BoxShape.circle,
        border: Border.all(color: AppColors.border),
      ),
      child: Text(
        initials,
        style: Theme.of(context).textTheme.labelMedium,
      ),
    );
  }
}

class _SearchBar extends StatelessWidget {
  const _SearchBar();

  @override
  Widget build(BuildContext context) {
    return Container(
      height: 52,
      padding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surface.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(AppRadius.pill),
        border: Border.all(color: AppColors.surface.withValues(alpha: 0.9)),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.search_rounded, color: AppColors.textSecondary),
          const SizedBox(width: AppSpacing.sm),
          Text(
            'Search tasks, notes & expenses',
            style: Theme.of(context).textTheme.bodyMedium,
          ),
        ],
      ),
    );
  }
}

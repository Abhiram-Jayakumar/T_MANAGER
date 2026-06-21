import 'package:flutter/material.dart';

import '../../models/app_user.dart';
import '../../state/auth_scope.dart';
import '../../state/finance_store.dart';
import '../../state/task_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/finance_stats.dart';
import '../../utils/gamification_stats.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_chip.dart';
import '../ai/ai_assistant_screen.dart';
import '../ai/ai_memory_screen.dart';
import '../insights/insights_screen.dart';
import '../settings/settings_screen.dart';

/// The "More" tab — account, achievements summary, settings and sign-out.
class MoreScreen extends StatelessWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AppUser? user = AuthScope.of(context).currentUser;
    final TaskStore tasks = TaskScope.of(context);
    final FinanceStore finance = FinanceScope.of(context);
    final GamificationStats game = GamificationStats.from(
      tasks: tasks.tasks,
      sessions: tasks.sessions,
      finance: FinanceStats.from(finance.transactions, finance.liabilities,
          planned: finance.planned),
    );

    return SafeArea(
      bottom: false,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenX, AppSpacing.lg,
            AppSpacing.screenX, AppSpacing.xxl),
        children: <Widget>[
          Text('More', style: text.headlineMedium),
          const SizedBox(height: AppSpacing.lg),

          // Account card.
          AppCard(
            onTap: () => Navigator.of(context).push(InsightsScreen.route()),
            child: Row(
              children: <Widget>[
                Container(
                  width: 52,
                  height: 52,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: AppColors.brandTint,
                    shape: BoxShape.circle,
                  ),
                  child: Text(user?.initials ?? '?',
                      style: text.titleMedium?.copyWith(color: AppColors.brand)),
                ),
                const SizedBox(width: AppSpacing.md),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: <Widget>[
                      Text(user?.firstName ?? 'Guest', style: text.titleMedium),
                      Text('${game.level.label} · ${game.points} pts',
                          style: text.bodySmall),
                    ],
                  ),
                ),
                Icon(Icons.chevron_right_rounded,
                    color: AppColors.textTertiary),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          _Group(
            title: 'AI advisor',
            children: <Widget>[
              _NavTile(
                icon: Icons.auto_awesome_rounded,
                label: 'Chat with your AI advisor',
                onTap: () =>
                    Navigator.of(context).push(AiAssistantScreen.route()),
              ),
              _NavTile(
                icon: Icons.psychology_outlined,
                label: 'AI memory',
                onTap: () => Navigator.of(context).push(AiMemoryScreen.route()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          _Group(
            title: 'Productivity',
            children: <Widget>[
              _NavTile(
                icon: Icons.insights_rounded,
                label: 'Insights & achievements',
                onTap: () => Navigator.of(context).push(InsightsScreen.route()),
              ),
              _NavTile(
                icon: Icons.settings_outlined,
                label: 'Settings',
                onTap: () => Navigator.of(context).push(SettingsScreen.route()),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),

          _SignOutTile(onTap: () => _confirmSignOut(context)),
        ],
      ),
    );
  }

  Future<void> _confirmSignOut(BuildContext context) async {
    final auth = AuthScope.of(context);
    final bool? ok = await showDialog<bool>(
      context: context,
      builder: (BuildContext ctx) => AlertDialog(
        backgroundColor: AppColors.surface,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppRadius.lg),
        ),
        title: const Text('Sign out?'),
        content: const Text('You can sign back in anytime.'),
        actions: <Widget>[
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: const Text('Cancel'),
          ),
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: const Text('Sign out',
                style: TextStyle(color: AppColors.danger)),
          ),
        ],
      ),
    );
    if (ok ?? false) await auth.signOut();
  }
}

class _Group extends StatelessWidget {
  const _Group({required this.title, required this.children});

  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(left: 2, bottom: AppSpacing.xs),
          child: Text(title.toUpperCase(),
              style: Theme.of(context).textTheme.labelSmall),
        ),
        AppCard(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Column(children: children),
        ),
      ],
    );
  }
}

class _NavTile extends StatelessWidget {
  const _NavTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding:
          const EdgeInsets.symmetric(horizontal: AppSpacing.sm),
      leading: IconChip(icon, size: 40, iconSize: 20),
      title: Text(label, style: Theme.of(context).textTheme.titleSmall),
      trailing: Icon(Icons.chevron_right_rounded,
          color: AppColors.textTertiary),
      onTap: onTap,
    );
  }
}

class _SignOutTile extends StatelessWidget {
  const _SignOutTile({required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      padding: EdgeInsets.zero,
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.md),
        child: Row(
          children: <Widget>[
            IconChip.tinted(Icons.logout_rounded,
                tint: AppColors.dangerTint, color: AppColors.danger,
                size: 40, iconSize: 20),
            const SizedBox(width: AppSpacing.sm),
            Text('Sign out',
                style: Theme.of(context)
                    .textTheme
                    .titleSmall
                    ?.copyWith(color: AppColors.danger)),
          ],
        ),
      ),
    );
  }
}

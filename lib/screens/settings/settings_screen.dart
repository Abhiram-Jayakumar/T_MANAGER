import 'package:flutter/material.dart';

import '../../app_config.dart';
import '../../state/auth_scope.dart';
import '../../state/prefs_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_chip.dart';
import '../../widgets/select_chip.dart';

/// App settings (Phase 12) — appearance, reminders, backend status, about.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const SettingsScreen());

  static String _themeLabel(ThemeMode m) => switch (m) {
        ThemeMode.system => 'System',
        ThemeMode.light => 'Light',
        ThemeMode.dark => 'Dark',
      };

  static IconData _themeIcon(ThemeMode m) => switch (m) {
        ThemeMode.system => Icons.brightness_auto_outlined,
        ThemeMode.light => Icons.light_mode_outlined,
        ThemeMode.dark => Icons.dark_mode_outlined,
      };

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final PrefsStore prefs = PrefsScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Settings'),
        titleTextStyle: text.titleLarge,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenX, AppSpacing.sm, AppSpacing.screenX, AppSpacing.xxl),
        children: <Widget>[
          _SettingsGroup(
            title: 'Appearance',
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('Theme', style: text.titleSmall),
                const SizedBox(height: AppSpacing.sm),
                Wrap(
                  spacing: AppSpacing.xs,
                  runSpacing: AppSpacing.xs,
                  children: <Widget>[
                    for (final ThemeMode m in ThemeMode.values)
                      SelectChip(
                        label: _themeLabel(m),
                        icon: _themeIcon(m),
                        selected: prefs.themeMode == m,
                        onTap: () => prefs.setThemeMode(m),
                      ),
                  ],
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          _SettingsGroup(
            title: 'Notifications',
            child: _InfoRow(
              icon: Icons.notifications_active_outlined,
              title: 'Task reminders',
              subtitle: 'Reminders fire on your device at the time you set per '
                  'task. Manage permission in system settings.',
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          _SettingsGroup(
            title: 'Data & sync',
            child: _InfoRow(
              icon: AppConfig.useFirebase
                  ? Icons.cloud_done_outlined
                  : Icons.smartphone_rounded,
              title: AppConfig.useFirebase
                  ? 'Firebase (cloud sync)'
                  : 'On-device (local)',
              subtitle: AppConfig.useFirebase
                  ? 'Your data syncs to Cloud Firestore.'
                  : 'Data lives on this device. See FIREBASE_SETUP.md to enable '
                      'cloud sync.',
            ),
          ),
          const SizedBox(height: AppSpacing.md),

          _SettingsGroup(
            title: 'About',
            child: Column(
              children: const <Widget>[
                _InfoRow(
                  icon: Icons.bolt_rounded,
                  title: 'T-Manager',
                  subtitle: 'Version 1.0.0 · AI productivity & finance manager.',
                ),
              ],
            ),
          ),
          const SizedBox(height: AppSpacing.lg),

          AppCard(
            onTap: () => _confirmSignOut(context),
            child: Row(
              children: <Widget>[
                IconChip.tinted(Icons.logout_rounded,
                    tint: AppColors.dangerTint,
                    color: AppColors.danger,
                    size: 40,
                    iconSize: 20),
                const SizedBox(width: AppSpacing.sm),
                Text('Sign out',
                    style: text.titleSmall?.copyWith(color: AppColors.danger)),
              ],
            ),
          ),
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

class _SettingsGroup extends StatelessWidget {
  const _SettingsGroup({required this.title, required this.child});

  final String title;
  final Widget child;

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
        AppCard(child: child),
      ],
    );
  }
}

class _InfoRow extends StatelessWidget {
  const _InfoRow({
    required this.icon,
    required this.title,
    required this.subtitle,
  });

  final IconData icon;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        IconChip(icon, size: 40, iconSize: 20),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Text(title, style: text.titleSmall),
              const SizedBox(height: 2),
              Text(subtitle, style: text.bodySmall),
            ],
          ),
        ),
      ],
    );
  }
}

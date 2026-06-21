import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Compact rounded action used inside card headers and rows.
///
/// [PillButton] is the muted light variant; [PillButton.dark] is the
/// high-emphasis near-black variant (e.g. the primary "Pay" action).
class PillButton extends StatelessWidget {
  const PillButton({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  }) : _dark = false;

  const PillButton.dark({
    super.key,
    required this.label,
    this.onPressed,
    this.icon,
  }) : _dark = true;

  final String label;
  final VoidCallback? onPressed;
  final IconData? icon;
  final bool _dark;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    final Color bg = !enabled
        ? AppColors.surfaceMuted
        : (_dark ? AppColors.ink : AppColors.surfaceMuted);
    final Color fg = !enabled
        ? AppColors.textTertiary
        : (_dark ? AppColors.onInk : AppColors.textPrimary);

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppRadius.sm),
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md,
            vertical: AppSpacing.sm,
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              if (icon != null) ...<Widget>[
                Icon(icon, size: 16, color: fg),
                const SizedBox(width: AppSpacing.xs),
              ],
              Text(
                label,
                style: Theme.of(context)
                    .textTheme
                    .labelMedium
                    ?.copyWith(color: fg),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

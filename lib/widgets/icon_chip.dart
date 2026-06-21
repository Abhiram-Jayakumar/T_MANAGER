import 'package:flutter/material.dart';

import '../theme/app_colors.dart';
import '../theme/app_spacing.dart';

/// Rounded-square icon container used as a leading element on cards and list
/// rows (the small bordered glyph tiles seen throughout the dashboard).
class IconChip extends StatelessWidget {
  const IconChip(
    this.icon, {
    super.key,
    this.size = 44,
    this.iconSize = 22,
    this.background,
    this.foreground,
    this.bordered = true,
  });

  /// Convenience constructor for a tinted (filled, borderless) chip.
  const IconChip.tinted(
    this.icon, {
    super.key,
    required Color tint,
    required Color color,
    this.size = 44,
    this.iconSize = 22,
  })  : background = tint,
        foreground = color,
        bordered = false;

  final IconData icon;
  final double size;
  final double iconSize;
  final Color? background;
  final Color? foreground;
  final bool bordered;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: background ?? AppColors.surface,
        borderRadius: BorderRadius.circular(AppRadius.sm),
        border: bordered ? Border.all(color: AppColors.border) : null,
      ),
      child: Icon(icon, size: iconSize, color: foreground ?? AppColors.textPrimary),
    );
  }
}

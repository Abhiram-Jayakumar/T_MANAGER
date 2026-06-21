import 'package:flutter/material.dart';

import '../theme/app_spacing.dart';
import 'icon_chip.dart';
import 'pill_button.dart';

/// The icon-chip + title (+ optional trailing pill) header used at the top of
/// each dashboard card.
class SectionHeader extends StatelessWidget {
  const SectionHeader({
    super.key,
    required this.icon,
    required this.title,
    this.actionLabel,
    this.onAction,
  });

  final IconData icon;
  final String title;
  final String? actionLabel;
  final VoidCallback? onAction;

  @override
  Widget build(BuildContext context) {
    return Row(
      children: <Widget>[
        IconChip(icon),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Text(
            title,
            style: Theme.of(context).textTheme.titleMedium,
          ),
        ),
        if (actionLabel != null) ...<Widget>[
          const SizedBox(width: AppSpacing.sm),
          PillButton(label: actionLabel!, onPressed: onAction),
        ],
      ],
    );
  }
}

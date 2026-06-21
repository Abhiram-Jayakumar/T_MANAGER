import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/formatters.dart';
import '../../../utils/productivity_stats.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_header.dart';

/// A 6-month focus-minutes trend (custom painted — no chart dependency).
/// Each bar shows a month's focused time; tasks completed are noted below.
/// The current month is emphasized.
class MonthlyTrendCard extends StatelessWidget {
  const MonthlyTrendCard({super.key, required this.stats});

  final ProductivityStats stats;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final int peak = stats.peakMonthlyMinutes;
    final int monthsTracked =
        stats.monthly.where((MonthlyFocus m) => m.minutes > 0).length;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.calendar_month_rounded,
            title: 'Monthly trend',
            actionLabel: monthsTracked > 0
                ? '$monthsTracked of 6 mo active'
                : 'Last 6 months',
            onAction: () {},
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 150,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < stats.monthly.length; i++)
                  Expanded(
                    child: _Bar(
                      month: stats.monthly[i],
                      peak: peak,
                      isCurrent: i == stats.monthly.length - 1,
                    ),
                  ),
              ],
            ),
          ),
          if (peak == 0) ...<Widget>[
            const SizedBox(height: AppSpacing.sm),
            Text(
              'Focus time will chart here as you log sessions.',
              style: text.labelSmall?.copyWith(color: AppColors.textTertiary),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.month, required this.peak, required this.isCurrent});

  final MonthlyFocus month;
  final int peak;
  final bool isCurrent;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    // Keep a visible stub for empty months; tallest bar fits the 150px box.
    final double t = peak == 0 ? 0 : month.minutes / peak;
    final double height = 6 + t * 70;
    final Color color = isCurrent ? AppColors.info : AppColors.infoTint;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Text(
          month.minutes == 0 ? '' : Formatters.duration(month.minutes),
          style: text.labelSmall?.copyWith(
            fontSize: 10,
            color: isCurrent ? AppColors.info : AppColors.textTertiary,
            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        const SizedBox(height: 4),
        AnimatedContainer(
          duration: const Duration(milliseconds: 300),
          curve: Curves.easeOut,
          margin: const EdgeInsets.symmetric(horizontal: 4),
          height: height,
          decoration: BoxDecoration(
            color: color,
            borderRadius: BorderRadius.circular(AppRadius.sm),
          ),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(
          month.monthAbbrev,
          style: text.labelSmall?.copyWith(
            color: isCurrent ? AppColors.textPrimary : AppColors.textTertiary,
            fontWeight: isCurrent ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
        Text(
          month.tasksCompleted == 0 ? '—' : '${month.tasksCompleted}✓',
          style: text.labelSmall?.copyWith(
            fontSize: 10,
            color: month.tasksCompleted > 0
                ? AppColors.success
                : AppColors.textTertiary,
          ),
        ),
      ],
    );
  }
}

import 'package:flutter/material.dart';

import '../../../theme/app_colors.dart';
import '../../../theme/app_spacing.dart';
import '../../../utils/formatters.dart';
import '../../../utils/productivity_stats.dart';
import '../../../widgets/app_card.dart';
import '../../../widgets/section_header.dart';

/// A lightweight 7-day focus-minutes bar chart (custom painted — no chart
/// dependency). Today's bar is emphasized.
class WeeklyFocusCard extends StatelessWidget {
  const WeeklyFocusCard({super.key, required this.stats});

  final ProductivityStats stats;

  @override
  Widget build(BuildContext context) {
    final int peak = stats.peakWeeklyMinutes;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.bar_chart_rounded,
            title: 'This week',
            actionLabel: '${Formatters.duration(stats.focusMinutesWeek)} focus',
            onAction: () {},
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            height: 140,
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.end,
              children: <Widget>[
                for (int i = 0; i < stats.weekly.length; i++)
                  Expanded(
                    child: _Bar(
                      day: stats.weekly[i],
                      peak: peak,
                      isToday: i == stats.weekly.length - 1,
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.day, required this.peak, required this.isToday});

  final DailyFocus day;
  final int peak;
  final bool isToday;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    // Keeps a visible stub even for zero/low days; max fits the 140px box.
    final double t = peak == 0 ? 0 : day.minutes / peak;
    final double height = 6 + t * 72;
    final Color color = isToday ? AppColors.brand : AppColors.brandTint;

    return Column(
      mainAxisAlignment: MainAxisAlignment.end,
      children: <Widget>[
        Text(
          day.minutes == 0 ? '' : '${day.minutes}',
          style: text.labelSmall?.copyWith(
            color: isToday ? AppColors.brand : AppColors.textTertiary,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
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
          day.weekdayLetter,
          style: text.labelSmall?.copyWith(
            color: isToday ? AppColors.textPrimary : AppColors.textTertiary,
            fontWeight: isToday ? FontWeight.w700 : FontWeight.w600,
          ),
        ),
      ],
    );
  }
}

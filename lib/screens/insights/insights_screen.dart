import 'package:flutter/material.dart';

import '../../models/achievement.dart';
import '../../models/liability.dart';
import '../../services/ai_service.dart';
import '../../state/ai_controller.dart';
import '../../state/ai_memory_store.dart';
import '../../state/finance_store.dart';
import '../../state/task_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/finance_stats.dart';
import '../../utils/gamification_stats.dart';
import '../../utils/productivity_stats.dart';
import '../../widgets/app_card.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import '../../widgets/select_chip.dart';
import '../home/widgets/weekly_focus_card.dart';
import 'widgets/monthly_trend_card.dart';

/// Insights & achievements dashboard (Phase 11) — scores, level, streak and
/// badges. Pushed from the More tab.
class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const InsightsScreen());

  @override
  Widget build(BuildContext context) {
    final TaskStore tasks = TaskScope.of(context);
    final FinanceStore finance = FinanceScope.of(context);
    final ProductivityStats prod =
        ProductivityStats.from(tasks.tasks, tasks.sessions);
    final FinanceStats fin = FinanceStats.from(
        finance.transactions, finance.liabilities,
        planned: finance.planned);
    final GamificationStats game = GamificationStats.from(
      tasks: tasks.tasks,
      sessions: tasks.sessions,
      finance: fin,
    );

    // Focus score: progress toward a 5h/week goal.
    final double focusScore = (prod.focusMinutesWeek / 300).clamp(0, 1);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('Insights'),
        titleTextStyle: Theme.of(context).textTheme.titleLarge,
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(
            AppSpacing.screenX, AppSpacing.sm, AppSpacing.screenX, AppSpacing.xxl),
        children: <Widget>[
          _LevelCard(game: game),
          const SizedBox(height: AppSpacing.md),
          _ScoresCard(
            productivity: prod.completionRate,
            focus: focusScore,
            financial: fin.healthScore,
          ),
          const SizedBox(height: AppSpacing.md),
          WeeklyFocusCard(stats: prod),
          const SizedBox(height: AppSpacing.md),
          MonthlyTrendCard(stats: prod),
          const SizedBox(height: AppSpacing.md),
          _AdvisorCard(fin: fin, liabilities: finance.liabilities),
          const SizedBox(height: AppSpacing.md),
          _ReportCard(prod: prod, fin: fin, game: game),
          const SizedBox(height: AppSpacing.md),
          _BadgesCard(game: game),
        ],
      ),
    );
  }
}

/// AI financial advisor (Phase 10) — Groq-generated debt strategy + tips.
class _AdvisorCard extends StatelessWidget {
  const _AdvisorCard({required this.fin, required this.liabilities});

  final FinanceStats fin;
  final List<Liability> liabilities;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AiController ai = AiScope.of(context);
    final String memory = AiMemoryScope.of(context).contextString;
    void run() => ai.generateAdvice(fin, liabilities, memory: memory);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.auto_awesome_rounded,
            title: 'AI financial advisor',
            actionLabel: ai.isConfigured && ai.adviceStatus == AiStatus.done
                ? 'Refresh'
                : null,
            onAction: ai.isConfigured && ai.adviceStatus == AiStatus.done
                ? run
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          if (!ai.isConfigured)
            Text(
              'Add a Groq API key to get a personalized debt-payoff plan and '
              'money tips from your finances.',
              style: text.bodyMedium,
            )
          else
            switch (ai.adviceStatus) {
              AiStatus.loading => Row(
                  children: <Widget>[
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Analyzing your finances…', style: text.bodyMedium),
                  ],
                ),
              AiStatus.done => Text(ai.adviceText,
                  style: text.bodyMedium?.copyWith(height: 1.5)),
              AiStatus.error => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(ai.adviceText,
                        style:
                            text.bodyMedium?.copyWith(color: AppColors.danger)),
                    const SizedBox(height: AppSpacing.sm),
                    _AdviceButton(label: 'Try again', onTap: run),
                  ],
                ),
              AiStatus.idle => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text('Get a debt-payoff strategy and tailored money moves.',
                        style: text.bodyMedium),
                    const SizedBox(height: AppSpacing.md),
                    _AdviceButton(label: 'Get advice', onTap: run),
                  ],
                ),
            },
        ],
      ),
    );
  }
}

class _AdviceButton extends StatelessWidget {
  const _AdviceButton({required this.label, required this.onTap});
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Align(
      alignment: Alignment.centerLeft,
      child: FilledButton(
        onPressed: onTap,
        style: FilledButton.styleFrom(minimumSize: const Size(0, 44)),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            const Icon(Icons.auto_awesome_rounded, size: 16),
            const SizedBox(width: AppSpacing.xs),
            Text(label),
          ],
        ),
      ),
    );
  }
}

/// AI narrative report (Phase 11) — daily/weekly/monthly review + action plan.
class _ReportCard extends StatelessWidget {
  const _ReportCard({
    required this.prod,
    required this.fin,
    required this.game,
  });

  final ProductivityStats prod;
  final FinanceStats fin;
  final GamificationStats game;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AiController ai = AiScope.of(context);
    final String memory = AiMemoryScope.of(context).contextString;

    void run(ReportPeriod period) =>
        ai.generateReport(period, prod, fin, game, memory: memory);

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.summarize_rounded,
            title: 'AI report',
            actionLabel:
                ai.isConfigured && ai.reportStatus == AiStatus.done ? 'Refresh' : null,
            onAction: ai.isConfigured && ai.reportStatus == AiStatus.done
                ? () => run(ai.reportPeriod)
                : null,
          ),
          const SizedBox(height: AppSpacing.md),
          if (!ai.isConfigured)
            Text(
              'Add an AI API key to get a narrative daily, weekly or monthly '
              'review with a personalized action plan.',
              style: text.bodyMedium,
            )
          else ...<Widget>[
            Wrap(
              spacing: AppSpacing.xs,
              children: <Widget>[
                for (final ReportPeriod p in ReportPeriod.values)
                  SelectChip(
                    label: p.label,
                    selected: ai.reportPeriod == p,
                    onTap: () => run(p),
                  ),
              ],
            ),
            const SizedBox(height: AppSpacing.md),
            switch (ai.reportStatus) {
              AiStatus.loading => Row(
                  children: <Widget>[
                    const SizedBox(
                        width: 16,
                        height: 16,
                        child: CircularProgressIndicator(strokeWidth: 2)),
                    const SizedBox(width: AppSpacing.sm),
                    Text('Writing your ${ai.reportPeriod.label.toLowerCase()} report…',
                        style: text.bodyMedium),
                  ],
                ),
              AiStatus.done => Text(ai.reportText,
                  style: text.bodyMedium?.copyWith(height: 1.5)),
              AiStatus.error => Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(ai.reportText,
                        style: text.bodyMedium?.copyWith(color: AppColors.danger)),
                    const SizedBox(height: AppSpacing.sm),
                    _AdviceButton(
                        label: 'Try again', onTap: () => run(ai.reportPeriod)),
                  ],
                ),
              AiStatus.idle => Text(
                  'Pick a period above to generate a review and action plan.',
                  style: text.bodyMedium,
                ),
            },
          ],
        ],
      ),
    );
  }
}

class _LevelCard extends StatelessWidget {
  const _LevelCard({required this.game});
  final GamificationStats game;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final AchievementLevel? next = game.level.next;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.lg),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: <Color>[AppColors.inkStatic, Color(0xFF2A2438)],
        ),
        borderRadius: BorderRadius.circular(AppRadius.xl),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: AppColors.brand.withValues(alpha: 0.25),
                  borderRadius: BorderRadius.circular(AppRadius.sm),
                ),
                child: const Icon(Icons.military_tech_rounded,
                    color: Color(0xFFC9B8FF)),
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(game.level.label,
                        style: text.titleMedium?.copyWith(color: AppColors.onInkStatic)),
                    Text('${game.points} pts · ${game.streakDays}-day streak 🔥',
                        style: text.labelSmall
                            ?.copyWith(color: AppColors.textTertiary)),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          ClipRRect(
            borderRadius: BorderRadius.circular(AppRadius.pill),
            child: LinearProgressIndicator(
              value: game.levelProgress,
              minHeight: 8,
              backgroundColor: AppColors.onInkStatic.withValues(alpha: 0.12),
              valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFC9B8FF)),
            ),
          ),
          const SizedBox(height: AppSpacing.xs),
          Text(
            next == null
                ? 'Top level reached — Elite Achiever!'
                : '${game.pointsToNext} pts to ${next.label}',
            style: text.labelSmall?.copyWith(color: AppColors.textTertiary),
          ),
        ],
      ),
    );
  }
}

class _ScoresCard extends StatelessWidget {
  const _ScoresCard({
    required this.productivity,
    required this.focus,
    required this.financial,
  });

  final double productivity;
  final double focus;
  final double financial;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
              icon: Icons.speed_rounded, title: 'Your scores'),
          const SizedBox(height: AppSpacing.lg),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: <Widget>[
              _ScoreRing(
                  label: 'Productivity',
                  value: productivity,
                  color: AppColors.brand),
              _ScoreRing(
                  label: 'Focus', value: focus, color: AppColors.info),
              _ScoreRing(
                  label: 'Financial',
                  value: financial,
                  color: AppColors.success),
            ],
          ),
        ],
      ),
    );
  }
}

class _ScoreRing extends StatelessWidget {
  const _ScoreRing(
      {required this.label, required this.value, required this.color});

  final String label;
  final double value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      children: <Widget>[
        ProgressRing(
          value: value,
          size: 76,
          stroke: 8,
          color: color,
          center: Text('${(value * 100).round()}', style: text.titleMedium),
        ),
        const SizedBox(height: AppSpacing.xs),
        Text(label, style: text.labelSmall),
      ],
    );
  }
}

class _BadgesCard extends StatelessWidget {
  const _BadgesCard({required this.game});
  final GamificationStats game;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.workspace_premium_outlined,
            title: 'Badges',
            actionLabel: '${game.earnedBadges}/${game.badges.length}',
            onAction: () {},
          ),
          const SizedBox(height: AppSpacing.md),
          GridView.count(
            crossAxisCount: 3,
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            mainAxisSpacing: AppSpacing.sm,
            crossAxisSpacing: AppSpacing.sm,
            childAspectRatio: 0.92,
            children: <Widget>[
              for (final AchievementBadge b in game.badges) _BadgeTile(badge: b),
            ],
          ),
        ],
      ),
    );
  }
}

class _BadgeTile extends StatelessWidget {
  const _BadgeTile({required this.badge});
  final AchievementBadge badge;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool earned = badge.earned;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.xs),
      decoration: BoxDecoration(
        color: earned ? AppColors.brandTint : AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
        border: Border.all(
            color: earned ? AppColors.brand.withValues(alpha: 0.3) : AppColors.border),
      ),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: <Widget>[
          Icon(badge.icon,
              size: 28,
              color: earned ? AppColors.brand : AppColors.textTertiary),
          const SizedBox(height: AppSpacing.xs),
          Text(
            badge.label,
            textAlign: TextAlign.center,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(
              color: earned ? AppColors.textPrimary : AppColors.textTertiary,
              fontWeight: FontWeight.w700,
            ),
          ),
          Text(
            earned ? 'Earned' : badge.hint,
            textAlign: TextAlign.center,
            maxLines: 2,
            overflow: TextOverflow.ellipsis,
            style: text.labelSmall?.copyWith(fontSize: 10),
          ),
        ],
      ),
    );
  }
}

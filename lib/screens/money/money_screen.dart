import 'package:flutter/material.dart';

import '../../models/liability.dart';
import '../../models/money.dart';
import '../../models/planned_entry.dart';
import '../../state/finance_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/finance_stats.dart';
import '../../utils/formatters.dart';
import '../../widgets/app_card.dart';
import '../../widgets/icon_chip.dart';
import '../../widgets/progress_ring.dart';
import '../../widgets/section_header.dart';
import 'widgets/liability_editor_sheet.dart';
import 'widgets/planned_editor_sheet.dart';
import 'widgets/transaction_editor_sheet.dart';

/// The Money tab — finance dashboard (Phase 8) + liabilities (Phase 9).
///
/// A month selector scopes the balance, spending breakdown and transactions to
/// a single calendar month so different months never blend together — and lets
/// the user step back through past months. The forward-looking Upcoming and
/// Liabilities cards always reflect *today*, regardless of the selected month.
class MoneyScreen extends StatefulWidget {
  const MoneyScreen({super.key});

  @override
  State<MoneyScreen> createState() => _MoneyScreenState();
}

class _MoneyScreenState extends State<MoneyScreen> {
  /// First day of the month currently being viewed.
  DateTime _selectedMonth = _firstOfMonth(DateTime.now());

  static DateTime _firstOfMonth(DateTime d) => DateTime(d.year, d.month, 1);

  /// Year/month as a single comparable integer.
  static int _monthIndex(DateTime d) => d.year * 12 + (d.month - 1);

  void _stepMonth(int delta) {
    setState(() {
      _selectedMonth =
          DateTime(_selectedMonth.year, _selectedMonth.month + delta, 1);
    });
  }

  @override
  Widget build(BuildContext context) {
    final FinanceStore store = FinanceScope.of(context);

    final DateTime currentMonth = _firstOfMonth(DateTime.now());
    final bool isCurrentMonth =
        _monthIndex(_selectedMonth) == _monthIndex(currentMonth);

    // Oldest month we have data for — caps how far back the user can step.
    final List<MoneyTransaction> allTxns = store.transactions;
    final DateTime earliestMonth = allTxns.isEmpty
        ? currentMonth
        : allTxns
            .map((MoneyTransaction t) => _firstOfMonth(t.date))
            .reduce((DateTime a, DateTime b) => a.isBefore(b) ? a : b);

    // Stats for the selected month (balance + spending) and for today
    // (the forward-looking upcoming/liabilities cards).
    final FinanceStats monthStats = FinanceStats.from(
      allTxns,
      store.liabilities,
      planned: store.planned,
      now: _selectedMonth,
    );
    final FinanceStats currentStats = FinanceStats.from(
      allTxns,
      store.liabilities,
      planned: store.planned,
    );

    // Transactions belonging to the selected month only.
    final List<MoneyTransaction> monthTxns = allTxns
        .where((MoneyTransaction t) =>
            t.date.year == _selectedMonth.year &&
            t.date.month == _selectedMonth.month)
        .toList();

    return SafeArea(
      bottom: false,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          _Header(
            onAdd: () => TransactionEditorSheet.show(context, store: store),
          ),
          _MonthSelector(
            month: _selectedMonth,
            canGoBack:
                _monthIndex(_selectedMonth) > _monthIndex(earliestMonth),
            canGoForward: !isCurrentMonth,
            onBack: () => _stepMonth(-1),
            onForward: () => _stepMonth(1),
          ),
          Expanded(
            child: ListView(
              padding: const EdgeInsets.fromLTRB(
                AppSpacing.screenX,
                0,
                AppSpacing.screenX,
                AppSpacing.xxl,
              ),
              children: <Widget>[
                _BalanceCard(
                  stats: monthStats,
                  savedLabel: isCurrentMonth
                      ? 'Saved this month'
                      : 'Saved in ${Formatters.monthYear(_selectedMonth)}',
                ),
                const SizedBox(height: AppSpacing.md),
                _UpcomingCard(store: store, stats: currentStats),
                const SizedBox(height: AppSpacing.md),
                if (monthStats.topExpenses.isNotEmpty) ...<Widget>[
                  _SpendingCard(stats: monthStats),
                  const SizedBox(height: AppSpacing.md),
                ],
                _LiabilitiesCard(store: store, stats: currentStats),
                const SizedBox(height: AppSpacing.md),
                _TransactionsCard(
                  store: store,
                  txns: monthTxns,
                  isCurrentMonth: isCurrentMonth,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// A `‹ June 2026 ›` strip that steps the viewed month back and forward.
class _MonthSelector extends StatelessWidget {
  const _MonthSelector({
    required this.month,
    required this.canGoBack,
    required this.canGoForward,
    required this.onBack,
    required this.onForward,
  });

  final DateTime month;
  final bool canGoBack;
  final bool canGoForward;
  final VoidCallback onBack;
  final VoidCallback onForward;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenX,
        0,
        AppSpacing.screenX,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          _ArrowButton(
            icon: Icons.chevron_left_rounded,
            onPressed: canGoBack ? onBack : null,
          ),
          Expanded(
            child: Text(
              Formatters.monthYear(month),
              textAlign: TextAlign.center,
              style: text.titleMedium,
            ),
          ),
          _ArrowButton(
            icon: Icons.chevron_right_rounded,
            onPressed: canGoForward ? onForward : null,
          ),
        ],
      ),
    );
  }
}

class _ArrowButton extends StatelessWidget {
  const _ArrowButton({required this.icon, required this.onPressed});
  final IconData icon;
  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    final bool enabled = onPressed != null;
    return Material(
      color: AppColors.surfaceMuted,
      shape: const CircleBorder(),
      child: InkWell(
        onTap: onPressed,
        customBorder: const CircleBorder(),
        child: SizedBox(
          width: 40,
          height: 40,
          child: Icon(
            icon,
            size: 24,
            color: enabled ? AppColors.textPrimary : AppColors.textTertiary,
          ),
        ),
      ),
    );
  }
}

class _Header extends StatelessWidget {
  const _Header({required this.onAdd});
  final VoidCallback onAdd;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(
        AppSpacing.screenX,
        AppSpacing.lg,
        AppSpacing.screenX,
        AppSpacing.sm,
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Text(
              'Money',
              style: Theme.of(context).textTheme.headlineMedium,
            ),
          ),
          Material(
            color: AppColors.ink,
            shape: const CircleBorder(),
            child: InkWell(
              onTap: onAdd,
              customBorder: const CircleBorder(),
              child: SizedBox(
                width: 48,
                height: 48,
                child: Icon(
                  Icons.add_rounded,
                  color: AppColors.onInk,
                  size: 26,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Balance / savings
// ---------------------------------------------------------------------------
class _BalanceCard extends StatelessWidget {
  const _BalanceCard({required this.stats, required this.savedLabel});
  final FinanceStats stats;
  final String savedLabel;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Row(
            children: <Widget>[
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(savedLabel, style: text.bodySmall),
                    const SizedBox(height: 2),
                    Text(
                      Formatters.money(stats.monthSavings),
                      style: text.headlineLarge,
                    ),
                  ],
                ),
              ),
              ProgressRing(
                value: stats.healthScore,
                size: 64,
                stroke: 7,
                color: AppColors.success,
                center: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Text('${stats.healthPercent}', style: text.titleSmall),
                    Text('health', style: text.labelSmall),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          Row(
            children: <Widget>[
              Expanded(
                child: _MiniStat(
                  label: 'Income',
                  value: Formatters.money(stats.monthIncome),
                  color: AppColors.success,
                ),
              ),
              Container(width: 1, height: 36, color: AppColors.border),
              Expanded(
                child: _MiniStat(
                  label: 'Expenses',
                  value: Formatters.money(stats.monthExpense),
                  color: AppColors.danger,
                  alignEnd: true,
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _MiniStat extends StatelessWidget {
  const _MiniStat({
    required this.label,
    required this.value,
    required this.color,
    this.alignEnd = false,
  });

  final String label;
  final String value;
  final Color color;
  final bool alignEnd;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: alignEnd
          ? CrossAxisAlignment.end
          : CrossAxisAlignment.start,
      children: <Widget>[
        Row(
          children: <Widget>[
            Container(
              width: 8,
              height: 8,
              decoration: BoxDecoration(
                color: color,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Text(label, style: text.labelSmall),
          ],
        ),
        const SizedBox(height: 4),
        Text(value, style: text.titleMedium),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Upcoming & plans (Phase 8b — forecast next months)
// ---------------------------------------------------------------------------
class _UpcomingCard extends StatelessWidget {
  const _UpcomingCard({required this.store, required this.stats});
  final FinanceStore store;
  final FinanceStats stats;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final List<PlannedEntry> plans = store.planned;
    final UpcomingMonth? next = stats.nextMonth;

    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.upcoming_outlined,
            title: 'Upcoming & plans',
            actionLabel: 'Add',
            onAction: () => PlannedEditorSheet.show(context, store: store),
          ),
          const SizedBox(height: AppSpacing.md),
          if (next != null) ...<Widget>[
            _Projection(month: next),
            const SizedBox(height: AppSpacing.md),
          ],
          if (plans.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
              child: Text(
                next == null
                    ? 'Plan a future expense or income (next month’s salary, a '
                          'bike service…) so you can see what’s coming.'
                    : 'Add planned items to sharpen the forecast.',
                style: text.bodySmall,
              ),
            )
          else
            for (final PlannedEntry p in plans)
              _PlannedRow(
                entry: p,
                onTap: () =>
                    PlannedEditorSheet.show(context, store: store, entry: p),
                onSettle: () => _settle(context, p),
                onDelete: () => _deleteWithUndo(context, p),
              ),
        ],
      ),
    );
  }

  void _settle(BuildContext context, PlannedEntry p) {
    store.settlePlanned(p);
    final ScaffoldMessengerState m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      SnackBar(
        content: Text(
          'Logged "${p.title}" as ${p.isIncome ? 'income' : 'an expense'}',
        ),
      ),
    );
  }

  void _deleteWithUndo(BuildContext context, PlannedEntry p) {
    store.deletePlanned(p.id);
    final ScaffoldMessengerState m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      SnackBar(
        content: Text('Removed plan "${p.title}"'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: const Color(0xFFC9B8FF),
          onPressed: () => store.restorePlanned(p),
        ),
      ),
    );
  }
}

class _Projection extends StatelessWidget {
  const _Projection({required this.month});
  final UpcomingMonth month;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool positive = month.net >= 0;
    final Color netColor = positive ? AppColors.success : AppColors.danger;
    return Container(
      padding: const EdgeInsets.all(AppSpacing.md),
      decoration: BoxDecoration(
        color: AppColors.surfaceMuted,
        borderRadius: BorderRadius.circular(AppRadius.md),
      ),
      child: Row(
        children: <Widget>[
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: <Widget>[
                Text('${month.monthAbbrev} outlook', style: text.labelSmall),
                const SizedBox(height: 2),
                Text(
                  '${positive ? '+' : '−'}${Formatters.money(month.net.abs())}',
                  style: text.titleLarge?.copyWith(color: netColor),
                ),
              ],
            ),
          ),
          _MiniStat(
            label: 'In',
            value: Formatters.money(month.plannedIncome),
            color: AppColors.success,
            alignEnd: true,
          ),
          const SizedBox(width: AppSpacing.md),
          _MiniStat(
            label: 'Out',
            value: Formatters.money(month.totalOut),
            color: AppColors.danger,
            alignEnd: true,
          ),
        ],
      ),
    );
  }
}

class _PlannedRow extends StatelessWidget {
  const _PlannedRow({
    required this.entry,
    required this.onTap,
    required this.onSettle,
    required this.onDelete,
  });
  final PlannedEntry entry;
  final VoidCallback onTap;
  final VoidCallback onSettle;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Dismissible(
      key: ValueKey<String>(entry.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.danger,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: <Widget>[
              IconChip.tinted(
                entry.category.icon,
                tint: entry.category.tint,
                color: entry.category.color,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      entry.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                    Text(
                      '${entry.category.label} · ${Formatters.dueInDays(entry.dueDate)}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.xs),
              Text(
                '${entry.isIncome ? '+' : '−'}${Formatters.money(entry.amount)}',
                style: text.titleSmall?.copyWith(
                  color: entry.isIncome
                      ? AppColors.success
                      : AppColors.textPrimary,
                ),
              ),
              IconButton(
                tooltip: 'Mark as done',
                visualDensity: VisualDensity.compact,
                icon: Icon(
                  Icons.check_circle_outline_rounded,
                  size: 20,
                  color: AppColors.textTertiary,
                ),
                onPressed: onSettle,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Spending breakdown
// ---------------------------------------------------------------------------
class _SpendingCard extends StatelessWidget {
  const _SpendingCard({required this.stats});
  final FinanceStats stats;

  @override
  Widget build(BuildContext context) {
    final List<CategorySpend> top = stats.topExpenses.take(5).toList();
    final double max = top.isEmpty ? 1 : top.first.amount;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          const SectionHeader(
            icon: Icons.pie_chart_outline_rounded,
            title: 'Where it went',
          ),
          const SizedBox(height: AppSpacing.md),
          for (final CategorySpend s in top) ...<Widget>[
            _SpendRow(spend: s, fraction: (s.amount / max).clamp(0.06, 1)),
            const SizedBox(height: AppSpacing.sm),
          ],
        ],
      ),
    );
  }
}

class _SpendRow extends StatelessWidget {
  const _SpendRow({required this.spend, required this.fraction});
  final CategorySpend spend;
  final double fraction;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Row(
      children: <Widget>[
        IconChip.tinted(
          spend.category.icon,
          tint: spend.category.tint,
          color: spend.category.color,
          size: 36,
          iconSize: 18,
        ),
        const SizedBox(width: AppSpacing.sm),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: <Widget>[
              Row(
                children: <Widget>[
                  Expanded(
                    child: Text(spend.category.label, style: text.titleSmall),
                  ),
                  Text(Formatters.money(spend.amount), style: text.titleSmall),
                ],
              ),
              const SizedBox(height: 6),
              ClipRRect(
                borderRadius: BorderRadius.circular(AppRadius.pill),
                child: LinearProgressIndicator(
                  value: fraction,
                  minHeight: 6,
                  backgroundColor: AppColors.surfaceMuted,
                  valueColor: AlwaysStoppedAnimation<Color>(
                    spend.category.color,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

// ---------------------------------------------------------------------------
// Liabilities
// ---------------------------------------------------------------------------
class _LiabilitiesCard extends StatelessWidget {
  const _LiabilitiesCard({required this.store, required this.stats});
  final FinanceStore store;
  final FinanceStats stats;

  @override
  Widget build(BuildContext context) {
    final List<Liability> items = store.liabilities;
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.account_balance_outlined,
            title: 'Liabilities',
            actionLabel: 'Add',
            onAction: () => LiabilityEditorSheet.show(context, store: store),
          ),
          const SizedBox(height: AppSpacing.md),
          Row(
            children: <Widget>[
              Expanded(
                child: _MiniStat(
                  label: 'Total debt',
                  value: Formatters.money(stats.totalDebt),
                  color: AppColors.danger,
                ),
              ),
              Expanded(
                child: _MiniStat(
                  label: 'Monthly EMI',
                  value: Formatters.money(stats.totalEmi),
                  color: AppColors.warning,
                  alignEnd: true,
                ),
              ),
            ],
          ),
          if (items.isNotEmpty) const Divider(height: AppSpacing.xl),
          for (int i = 0; i < items.length; i++) ...<Widget>[
            _LiabilityRow(
              liability: items[i],
              onTap: () => LiabilityEditorSheet.show(
                context,
                store: store,
                liability: items[i],
              ),
            ),
            if (i != items.length - 1) const SizedBox(height: AppSpacing.md),
          ],
        ],
      ),
    );
  }
}

class _LiabilityRow extends StatelessWidget {
  const _LiabilityRow({required this.liability, required this.onTap});
  final Liability liability;
  final VoidCallback onTap;

  /// e.g. ` · 5 yr` when a tenure is set, otherwise empty.
  static String _tenureLabel(Liability l) {
    final double? years = l.termYears;
    if (years == null) return '';
    final String n =
        years == years.roundToDouble() ? years.toStringAsFixed(0) : '$years';
    return ' · $n yr';
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final double? paid = liability.progressFraction;
    final Color due = liability.urgencyColor();
    final int? paidMonths = liability.paidMonths;
    final int? termMonths = liability.termMonths;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(AppRadius.md),
      child: Column(
        children: <Widget>[
          Row(
            children: <Widget>[
              IconChip(liability.type.icon, size: 40, iconSize: 20),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(liability.name, style: text.titleSmall),
                    const SizedBox(height: 2),
                    Text(
                      '${Formatters.money(liability.emiAmount)}/mo'
                      '${_tenureLabel(liability)} · '
                      '${Formatters.dueInDays(liability.nextDueDate())}',
                      style: text.bodySmall?.copyWith(color: due),
                    ),
                  ],
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: <Widget>[
                  Text(
                    Formatters.money(liability.balance),
                    style: text.titleSmall,
                  ),
                  Text(
                    '${liability.interestRate.toStringAsFixed(1)}% APR',
                    style: text.labelSmall,
                  ),
                ],
              ),
            ],
          ),
          if (paid != null) ...<Widget>[
            const SizedBox(height: AppSpacing.xs),
            ClipRRect(
              borderRadius: BorderRadius.circular(AppRadius.pill),
              child: LinearProgressIndicator(
                value: paid,
                minHeight: 5,
                backgroundColor: AppColors.surfaceMuted,
                valueColor: const AlwaysStoppedAnimation<Color>(
                  AppColors.success,
                ),
              ),
            ),
            if (paidMonths != null && termMonths != null) ...<Widget>[
              const SizedBox(height: AppSpacing.xxs),
              Align(
                alignment: Alignment.centerLeft,
                child: Text(
                  'Paid $paidMonths of $termMonths EMIs · '
                  '${liability.remainingMonths} left',
                  style: text.labelSmall,
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }
}

// ---------------------------------------------------------------------------
// Transactions
// ---------------------------------------------------------------------------
class _TransactionsCard extends StatelessWidget {
  const _TransactionsCard({
    required this.store,
    required this.txns,
    required this.isCurrentMonth,
  });
  final FinanceStore store;
  final List<MoneyTransaction> txns;
  final bool isCurrentMonth;

  @override
  Widget build(BuildContext context) {
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          SectionHeader(
            icon: Icons.receipt_long_outlined,
            title: isCurrentMonth ? 'This month' : 'Transactions',
          ),
          const SizedBox(height: AppSpacing.xs),
          if (txns.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: AppSpacing.md),
              child: Text(
                'No transactions this month',
                style: Theme.of(context).textTheme.bodyMedium,
              ),
            )
          else
            for (final MoneyTransaction t in txns)
              _TxnRow(
                txn: t,
                onTap: () => TransactionEditorSheet.show(
                  context,
                  store: store,
                  existing: t,
                ),
                onDelete: () => _deleteWithUndo(context, store, t),
              ),
        ],
      ),
    );
  }

  static void _deleteWithUndo(
    BuildContext context,
    FinanceStore store,
    MoneyTransaction t,
  ) {
    store.deleteTransaction(t.id);
    final ScaffoldMessengerState m = ScaffoldMessenger.of(context);
    m.clearSnackBars();
    m.showSnackBar(
      SnackBar(
        content: Text('Deleted "${t.title}"'),
        action: SnackBarAction(
          label: 'Undo',
          textColor: const Color(0xFFC9B8FF),
          onPressed: () => store.restoreTransaction(t),
        ),
      ),
    );
  }
}

class _TxnRow extends StatelessWidget {
  const _TxnRow({
    required this.txn,
    required this.onTap,
    required this.onDelete,
  });
  final MoneyTransaction txn;
  final VoidCallback onTap;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Dismissible(
      key: ValueKey<String>(txn.id),
      direction: DismissDirection.endToStart,
      onDismissed: (_) => onDelete(),
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: AppSpacing.sm),
        child: const Icon(
          Icons.delete_outline_rounded,
          color: AppColors.danger,
        ),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppRadius.md),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: AppSpacing.xs),
          child: Row(
            children: <Widget>[
              IconChip.tinted(
                txn.category.icon,
                tint: txn.category.tint,
                color: txn.category.color,
                size: 40,
                iconSize: 20,
              ),
              const SizedBox(width: AppSpacing.sm),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: <Widget>[
                    Text(
                      txn.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: text.titleSmall,
                    ),
                    Text(
                      '${txn.category.label} · ${Formatters.shortDate(txn.date)}',
                      style: text.bodySmall,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppSpacing.sm),
              Text(
                '${txn.isIncome ? '+' : '−'}${Formatters.money(txn.amount)}',
                style: text.titleSmall?.copyWith(
                  color: txn.isIncome
                      ? AppColors.success
                      : AppColors.textPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

import '../models/liability.dart';
import '../models/money.dart';
import '../models/planned_entry.dart';

/// Expense total for one category (for the breakdown bars).
class CategorySpend {
  const CategorySpend({required this.category, required this.amount});
  final TxnCategory category;
  final double amount;
}

/// One calendar month's cash-flow totals, used for the past-data trend the AI
/// reasons over.
class MonthlyFinance {
  const MonthlyFinance({
    required this.month,
    required this.income,
    required this.expense,
  });

  /// First day of the month this bucket represents.
  final DateTime month;
  final double income;
  final double expense;

  double get savings => income - expense;

  /// Three-letter month label (Jan … Dec).
  String get monthAbbrev => const <String>[
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ][month.month - 1];
}

/// A forecast for one upcoming month: planned income/expense the user has
/// flagged plus the recurring EMIs that fall due. Lets the user (and the AI)
/// see next month before it arrives.
class UpcomingMonth {
  const UpcomingMonth({
    required this.month,
    required this.plannedIncome,
    required this.plannedExpense,
    required this.emiDue,
    required this.entries,
  });

  /// First day of the month this forecast covers.
  final DateTime month;
  final double plannedIncome;
  final double plannedExpense;

  /// Recurring EMI outflow expected this month (from liabilities).
  final double emiDue;
  final List<PlannedEntry> entries;

  /// All expected outflow (planned expenses + EMIs).
  double get totalOut => plannedExpense + emiDue;

  /// Projected net cash flow for the month.
  double get net => plannedIncome - totalOut;

  bool get hasActivity => entries.isNotEmpty || emiDue > 0;

  String get monthAbbrev => const <String>[
        'Jan', 'Feb', 'Mar', 'Apr', 'May', 'Jun',
        'Jul', 'Aug', 'Sep', 'Oct', 'Nov', 'Dec',
      ][month.month - 1];
}

/// Derived finance metrics, computed purely from transactions + liabilities.
class FinanceStats {
  const FinanceStats({
    required this.monthIncome,
    required this.monthExpense,
    required this.monthSavings,
    required this.totalDebt,
    required this.totalEmi,
    required this.topExpenses,
    required this.recentMonths,
    required this.upcoming,
    required this.healthScore,
  });

  final double monthIncome;
  final double monthExpense;
  final double monthSavings;
  final double totalDebt;
  final double totalEmi;
  final List<CategorySpend> topExpenses;

  /// Last 6 months of cash flow, oldest → newest (newest = current month).
  final List<MonthlyFinance> recentMonths;

  /// Next 3 months of planned cash flow (soonest first). Empty when nothing is
  /// planned and there are no liabilities.
  final List<UpcomingMonth> upcoming;

  /// The nearest upcoming month with any activity, or null.
  UpcomingMonth? get nextMonth {
    for (final UpcomingMonth m in upcoming) {
      if (m.hasActivity) return m;
    }
    return null;
  }

  /// 0..1 composite financial-health score.
  final double healthScore;

  /// Average monthly savings across months that had any activity (0 if none).
  double get avgMonthlySavings {
    final List<MonthlyFinance> active = recentMonths
        .where((MonthlyFinance m) => m.income > 0 || m.expense > 0)
        .toList();
    if (active.isEmpty) return 0;
    return active.fold(0.0, (double s, MonthlyFinance m) => s + m.savings) /
        active.length;
  }

  double get savingsRate => monthIncome <= 0 ? 0 : monthSavings / monthIncome;
  int get savingsRatePercent => (savingsRate * 100).round();
  int get healthPercent => (healthScore * 100).round();

  static bool _sameMonth(DateTime a, DateTime b) =>
      a.year == b.year && a.month == b.month;

  factory FinanceStats.from(
    List<MoneyTransaction> txns,
    List<Liability> liabilities, {
    List<PlannedEntry> planned = const <PlannedEntry>[],
    DateTime? now,
  }) {
    final DateTime ref = now ?? DateTime.now();

    double income = 0;
    double expense = 0;
    final Map<TxnCategory, double> byCategory = <TxnCategory, double>{};
    for (final MoneyTransaction t in txns) {
      if (!_sameMonth(t.date, ref)) continue;
      if (t.isIncome) {
        income += t.amount;
      } else {
        expense += t.amount;
        byCategory[t.category] = (byCategory[t.category] ?? 0) + t.amount;
      }
    }

    final List<CategorySpend> top = byCategory.entries
        .map((MapEntry<TxnCategory, double> e) =>
            CategorySpend(category: e.key, amount: e.value))
        .toList()
      ..sort((CategorySpend a, CategorySpend b) => b.amount.compareTo(a.amount));

    // Past-data trend: last 6 months of income/expense (oldest → newest).
    final List<MonthlyFinance> recentMonths = <MonthlyFinance>[];
    for (int i = 5; i >= 0; i--) {
      final DateTime month = DateTime(ref.year, ref.month - i, 1);
      double mIncome = 0;
      double mExpense = 0;
      for (final MoneyTransaction t in txns) {
        if (!_sameMonth(t.date, month)) continue;
        if (t.isIncome) {
          mIncome += t.amount;
        } else {
          mExpense += t.amount;
        }
      }
      recentMonths
          .add(MonthlyFinance(month: month, income: mIncome, expense: mExpense));
    }

    final double totalDebt =
        liabilities.fold(0, (double s, Liability l) => s + l.balance);
    final double totalEmi =
        liabilities.fold(0, (double s, Liability l) => s + l.emiAmount);

    // Recurring monthly EMI outflow still owed (active liabilities).
    final double monthlyEmiDue = liabilities
        .where((Liability l) => l.balance > 0)
        .fold(0.0, (double s, Liability l) => s + l.emiAmount);

    // Forecast the next 3 months (strictly future) from planned entries + EMIs.
    final List<UpcomingMonth> upcoming = <UpcomingMonth>[];
    for (int i = 1; i <= 3; i++) {
      final DateTime month = DateTime(ref.year, ref.month + i, 1);
      final List<PlannedEntry> entries = planned
          .where((PlannedEntry p) => _sameMonth(p.dueDate, month))
          .toList()
        ..sort((PlannedEntry a, PlannedEntry b) =>
            a.dueDate.compareTo(b.dueDate));
      double pIncome = 0;
      double pExpense = 0;
      for (final PlannedEntry p in entries) {
        if (p.isIncome) {
          pIncome += p.amount;
        } else {
          pExpense += p.amount;
        }
      }
      upcoming.add(UpcomingMonth(
        month: month,
        plannedIncome: pIncome,
        plannedExpense: pExpense,
        emiDue: monthlyEmiDue,
        entries: entries,
      ));
    }

    final double savings = income - expense;
    final double savingsRate = income <= 0 ? 0 : savings / income;
    final double debtPenalty =
        (income <= 0 ? 0.5 : (totalEmi / income)).clamp(0, 0.5).toDouble();
    final double health =
        (0.3 + savingsRate.clamp(0, 1) * 0.7 - debtPenalty * 0.4).clamp(0, 1);

    return FinanceStats(
      monthIncome: income,
      monthExpense: expense,
      monthSavings: savings,
      totalDebt: totalDebt,
      totalEmi: totalEmi,
      topExpenses: top,
      recentMonths: recentMonths,
      upcoming: upcoming,
      healthScore: health,
    );
  }
}

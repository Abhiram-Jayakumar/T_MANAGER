import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/models/liability.dart';
import 'package:t_manager/models/money.dart';
import 'package:t_manager/models/planned_entry.dart';
import 'package:t_manager/utils/finance_stats.dart';

void main() {
  final DateTime now = DateTime(2026, 6, 20);
  final DateTime thisMonth = DateTime(2026, 6, 3);
  final DateTime lastMonth = DateTime(2026, 5, 3);

  MoneyTransaction txn(String id, double amount, TxnCategory cat, DateTime d) =>
      MoneyTransaction(id: id, title: id, amount: amount, category: cat, date: d);

  test('sums income/expense for the current month only', () {
    final List<MoneyTransaction> txns = <MoneyTransaction>[
      txn('a', 5000, TxnCategory.salary, thisMonth),
      txn('b', 1500, TxnCategory.rent, thisMonth),
      txn('c', 500, TxnCategory.food, thisMonth),
      txn('old', 9999, TxnCategory.salary, lastMonth), // ignored
    ];
    final FinanceStats s = FinanceStats.from(txns, <Liability>[], now: now);
    expect(s.monthIncome, 5000);
    expect(s.monthExpense, 2000);
    expect(s.monthSavings, 3000);
    expect(s.savingsRatePercent, 60);
  });

  test('ranks top expense categories', () {
    final List<MoneyTransaction> txns = <MoneyTransaction>[
      txn('a', 1500, TxnCategory.rent, thisMonth),
      txn('b', 500, TxnCategory.food, thisMonth),
      txn('c', 200, TxnCategory.food, thisMonth),
    ];
    final FinanceStats s = FinanceStats.from(txns, <Liability>[], now: now);
    expect(s.topExpenses.first.category, TxnCategory.rent);
    expect(s.topExpenses[1].category, TxnCategory.food);
    expect(s.topExpenses[1].amount, 700);
  });

  test('builds a 6-month history with correct per-month cash flow', () {
    final List<MoneyTransaction> txns = <MoneyTransaction>[
      txn('a', 5000, TxnCategory.salary, thisMonth),
      txn('b', 2000, TxnCategory.rent, thisMonth),
      txn('c', 4000, TxnCategory.salary, lastMonth),
      txn('d', 1000, TxnCategory.food, lastMonth),
    ];
    final FinanceStats s = FinanceStats.from(txns, <Liability>[], now: now);
    expect(s.recentMonths.length, 6);

    final MonthlyFinance june = s.recentMonths.last;
    expect(june.month.month, 6);
    expect(june.savings, 3000);
    expect(june.monthAbbrev, 'Jun');

    final MonthlyFinance may =
        s.recentMonths.firstWhere((MonthlyFinance m) => m.month.month == 5);
    expect(may.income, 4000);
    expect(may.expense, 1000);
    expect(may.savings, 3000);

    // Both active months saved 3000 → avg 3000.
    expect(s.avgMonthlySavings, 3000);
  });

  test('avgMonthlySavings is zero with no activity', () {
    final FinanceStats s =
        FinanceStats.from(<MoneyTransaction>[], <Liability>[], now: now);
    expect(s.avgMonthlySavings, 0);
  });

  test('petrol and household are expense categories', () {
    expect(TxnCategory.petrol.type, TxnType.expense);
    expect(TxnCategory.household.type, TxnType.expense);
    expect(TxnCategory.ofType(TxnType.expense), contains(TxnCategory.petrol));
  });

  test('forecasts upcoming months from planned entries plus EMIs', () {
    final DateTime nextMonth = DateTime(2026, 7, 5);
    final List<PlannedEntry> planned = <PlannedEntry>[
      PlannedEntry(
        id: 'p1',
        title: 'Salary credit',
        amount: 5000,
        category: TxnCategory.salary,
        dueDate: nextMonth,
      ),
      PlannedEntry(
        id: 'p2',
        title: 'Bike service',
        amount: 200,
        category: TxnCategory.petrol,
        dueDate: nextMonth.add(const Duration(days: 4)),
      ),
    ];
    final List<Liability> debts = <Liability>[
      const Liability(
        id: 'l1',
        name: 'Card',
        type: LiabilityType.creditCard,
        balance: 3000,
        emiAmount: 300,
        interestRate: 20,
        dueDay: 5,
      ),
    ];
    final FinanceStats s =
        FinanceStats.from(<MoneyTransaction>[], debts, planned: planned, now: now);

    expect(s.upcoming.length, 3);
    final UpcomingMonth july = s.upcoming.first;
    expect(july.month.month, 7);
    expect(july.plannedIncome, 5000);
    expect(july.plannedExpense, 200);
    expect(july.emiDue, 300); // recurring EMI counted
    expect(july.totalOut, 500);
    expect(july.net, 4500);
    expect(s.nextMonth, isNotNull);
    expect(s.nextMonth!.month.month, 7);
  });

  test('upcoming is empty of activity with no plans or liabilities', () {
    final FinanceStats s =
        FinanceStats.from(<MoneyTransaction>[], <Liability>[], now: now);
    expect(s.upcoming.length, 3);
    expect(s.nextMonth, isNull); // no planned entries, no EMIs
  });

  test('aggregates liabilities and lowers health with high EMI load', () {
    final List<MoneyTransaction> txns = <MoneyTransaction>[
      txn('a', 2000, TxnCategory.salary, thisMonth),
    ];
    final List<Liability> debts = <Liability>[
      const Liability(
        id: 'l1',
        name: 'Card',
        type: LiabilityType.creditCard,
        balance: 3000,
        emiAmount: 800,
        interestRate: 20,
        dueDay: 5,
      ),
    ];
    final FinanceStats s = FinanceStats.from(txns, debts, now: now);
    expect(s.totalDebt, 3000);
    expect(s.totalEmi, 800);
    expect(s.healthScore, lessThan(1));
    expect(s.healthScore, greaterThanOrEqualTo(0));
  });
}

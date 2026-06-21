import '../models/liability.dart';
import '../models/money.dart';
import '../models/planned_entry.dart';

/// Sample income/expense and liability data so the Money tab renders
/// realistically before a backend is wired in.
abstract final class SampleFinanceData {
  SampleFinanceData._();

  static List<PlannedEntry> planned() {
    final DateTime now = DateTime.now();
    final DateTime nextMonth = DateTime(now.year, now.month + 1);
    return <PlannedEntry>[
      PlannedEntry(
        id: 'p1',
        title: 'Salary credit',
        amount: 430000,
        category: TxnCategory.salary,
        dueDate: nextMonth,
      ),
      PlannedEntry(
        id: 'p2',
        title: 'Bike service',
        amount: 15000,
        category: TxnCategory.petrol,
        dueDate: nextMonth.add(const Duration(days: 9)),
      ),
    ];
  }

  static List<MoneyTransaction> transactions() {
    final DateTime now = DateTime.now();
    final DateTime m = DateTime(now.year, now.month);
    return <MoneyTransaction>[
      MoneyTransaction(
        id: 'x1',
        title: 'Monthly salary',
        amount: 430000,
        category: TxnCategory.salary,
        date: m.add(const Duration(days: 0)),
      ),
      MoneyTransaction(
        id: 'x2',
        title: 'Design project',
        amount: 83000,
        category: TxnCategory.freelance,
        date: m.add(const Duration(days: 6)),
      ),
      MoneyTransaction(
        id: 'x3',
        title: 'Apartment rent',
        amount: 125000,
        category: TxnCategory.rent,
        date: m.add(const Duration(days: 1)),
      ),
      MoneyTransaction(
        id: 'x4',
        title: 'Groceries',
        amount: 35000,
        category: TxnCategory.food,
        date: m.add(const Duration(days: 8)),
      ),
      MoneyTransaction(
        id: 'x5',
        title: 'Fuel & transit',
        amount: 20000,
        category: TxnCategory.transport,
        date: m.add(const Duration(days: 10)),
      ),
      MoneyTransaction(
        id: 'x6',
        title: 'New headphones',
        amount: 27000,
        category: TxnCategory.shopping,
        date: m.add(const Duration(days: 12)),
      ),
      MoneyTransaction(
        id: 'x7',
        title: 'Utilities & phone',
        amount: 15000,
        category: TxnCategory.bills,
        date: m.add(const Duration(days: 14)),
      ),
      MoneyTransaction(
        id: 'x8',
        title: 'Streaming & cinema',
        amount: 8000,
        category: TxnCategory.entertainment,
        date: m.add(const Duration(days: 15)),
      ),
    ];
  }

  static List<Liability> liabilities() {
    return <Liability>[
      const Liability(
        id: 'l1',
        name: 'Visa Platinum',
        type: LiabilityType.creditCard,
        balance: 200000,
        emiAmount: 21000,
        interestRate: 19.99,
        dueDay: 5,
        principal: 330000,
      ),
      const Liability(
        id: 'l2',
        name: 'Car loan',
        type: LiabilityType.vehicle,
        balance: 980000,
        emiAmount: 34000,
        interestRate: 9.5,
        dueDay: 12,
        principal: 1825000,
      ),
      const Liability(
        id: 'l3',
        name: 'Student loan',
        type: LiabilityType.education,
        balance: 715000,
        emiAmount: 15000,
        interestRate: 6.0,
        dueDay: 20,
        principal: 1250000,
      ),
    ];
  }
}

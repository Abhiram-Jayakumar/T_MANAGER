import '../models/liability.dart';
import '../models/money.dart';
import '../models/planned_entry.dart';

/// Persistence contract for finance data. Mirrors [TaskRepository]; a Firestore
/// implementation can be added later behind the same interface.
abstract interface class FinanceRepository {
  Future<List<MoneyTransaction>> loadTransactions();
  Future<void> saveTransaction(MoneyTransaction txn);
  Future<void> deleteTransaction(String id);

  Future<List<Liability>> loadLiabilities();
  Future<void> saveLiability(Liability liability);
  Future<void> deleteLiability(String id);

  Future<List<PlannedEntry>> loadPlanned();
  Future<void> savePlanned(PlannedEntry entry);
  Future<void> deletePlanned(String id);
}

import '../models/liability.dart';
import '../models/money.dart';
import '../models/planned_entry.dart';
import 'finance_repository.dart';
import 'sample_finance_data.dart';

/// In-memory finance repository (sample seed). The store holds the working
/// copy; writes are no-ops in-process.
class LocalFinanceRepository implements FinanceRepository {
  @override
  Future<List<MoneyTransaction>> loadTransactions() async =>
      SampleFinanceData.transactions();

  @override
  Future<void> saveTransaction(MoneyTransaction txn) async {}

  @override
  Future<void> deleteTransaction(String id) async {}

  @override
  Future<List<Liability>> loadLiabilities() async =>
      SampleFinanceData.liabilities();

  @override
  Future<void> saveLiability(Liability liability) async {}

  @override
  Future<void> deleteLiability(String id) async {}

  @override
  Future<List<PlannedEntry>> loadPlanned() async =>
      SampleFinanceData.planned();

  @override
  Future<void> savePlanned(PlannedEntry entry) async {}

  @override
  Future<void> deletePlanned(String id) async {}
}

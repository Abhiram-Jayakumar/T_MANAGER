import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/data/finance_repository.dart';
import 'package:t_manager/models/liability.dart';
import 'package:t_manager/models/money.dart';
import 'package:t_manager/models/planned_entry.dart';
import 'package:t_manager/state/finance_store.dart';

/// Empty in-memory repo so the store starts clean (no sample seed).
class _EmptyFinanceRepo implements FinanceRepository {
  @override
  Future<List<MoneyTransaction>> loadTransactions() async =>
      <MoneyTransaction>[];
  @override
  Future<void> saveTransaction(MoneyTransaction txn) async {}
  @override
  Future<void> deleteTransaction(String id) async {}
  @override
  Future<List<Liability>> loadLiabilities() async => <Liability>[];
  @override
  Future<void> saveLiability(Liability liability) async {}
  @override
  Future<void> deleteLiability(String id) async {}
  @override
  Future<List<PlannedEntry>> loadPlanned() async => <PlannedEntry>[];
  @override
  Future<void> savePlanned(PlannedEntry entry) async {}
  @override
  Future<void> deletePlanned(String id) async {}
}

PlannedEntry _plan(String id) => PlannedEntry(
      id: id,
      title: 'Bike service',
      amount: 200,
      category: TxnCategory.petrol,
      dueDate: DateTime(2026, 7, 10),
    );

void main() {
  test('planned add/delete/restore keep the list in sync, soonest first', () {
    final FinanceStore store = FinanceStore(_EmptyFinanceRepo());
    store.addPlanned(PlannedEntry(
      id: 'a',
      title: 'Salary',
      amount: 5000,
      category: TxnCategory.salary,
      dueDate: DateTime(2026, 8, 1),
    ));
    store.addPlanned(_plan('b')); // July — earlier
    expect(store.planned.first.id, 'b'); // sorted by dueDate

    store.deletePlanned('b');
    expect(store.planned, hasLength(1));

    store.restorePlanned(_plan('b'));
    expect(store.planned, hasLength(2));
  });

  test('settlePlanned converts a plan into a transaction and removes it', () {
    final FinanceStore store = FinanceStore(_EmptyFinanceRepo());
    final PlannedEntry p = _plan('b');
    store.addPlanned(p);
    expect(store.planned, hasLength(1));
    expect(store.transactions, isEmpty);

    store.settlePlanned(p);
    expect(store.planned, isEmpty);
    expect(store.transactions, hasLength(1));
    expect(store.transactions.first.title, 'Bike service');
    expect(store.transactions.first.amount, 200);
  });
}

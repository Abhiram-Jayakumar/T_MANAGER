import 'package:flutter/widgets.dart';

import '../data/finance_repository.dart';
import '../models/liability.dart';
import '../models/money.dart';
import '../models/planned_entry.dart';
import '../services/notification_service.dart';

/// Holds transactions + liabilities and persists changes through a
/// [FinanceRepository]. Same optimistic pattern as [TaskStore].
class FinanceStore extends ChangeNotifier {
  FinanceStore(
    this._repo, {
    this.notifications = const NoopNotificationService(),
  });

  final FinanceRepository _repo;
  final NotificationService notifications;

  List<MoneyTransaction> _txns = <MoneyTransaction>[];
  List<Liability> _liabilities = <Liability>[];
  List<PlannedEntry> _planned = <PlannedEntry>[];
  bool _loading = true;

  bool get isLoading => _loading;

  /// Transactions, most recent first.
  List<MoneyTransaction> get transactions {
    final List<MoneyTransaction> sorted = List<MoneyTransaction>.of(_txns)
      ..sort((MoneyTransaction a, MoneyTransaction b) => b.date.compareTo(a.date));
    return List<MoneyTransaction>.unmodifiable(sorted);
  }

  /// Liabilities, soonest due first.
  List<Liability> get liabilities {
    final List<Liability> sorted = List<Liability>.of(_liabilities)
      ..sort((Liability a, Liability b) =>
          a.nextDueDate().compareTo(b.nextDueDate()));
    return List<Liability>.unmodifiable(sorted);
  }

  /// Planned entries, soonest due first.
  List<PlannedEntry> get planned {
    final List<PlannedEntry> sorted = List<PlannedEntry>.of(_planned)
      ..sort((PlannedEntry a, PlannedEntry b) =>
          a.dueDate.compareTo(b.dueDate));
    return List<PlannedEntry>.unmodifiable(sorted);
  }

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _txns = List<MoneyTransaction>.of(await _repo.loadTransactions());
      _liabilities = List<Liability>.of(await _repo.loadLiabilities());
      _planned = List<PlannedEntry>.of(await _repo.loadPlanned());
      // (Re)schedule EMI reminders for everything loaded.
      for (final Liability l in _liabilities) {
        notifications.scheduleLiabilityReminders(l);
      }
    } catch (e) {
      debugPrint('FinanceStore.load failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  // ---- Transactions ---------------------------------------------------------
  void addTransaction(MoneyTransaction txn) {
    _txns.add(txn);
    notifyListeners();
    _repo.saveTransaction(txn);
  }

  void updateTransaction(MoneyTransaction txn) {
    final int i = _txns.indexWhere((MoneyTransaction t) => t.id == txn.id);
    if (i == -1) return;
    _txns[i] = txn;
    notifyListeners();
    _repo.saveTransaction(txn);
  }

  void deleteTransaction(String id) {
    _txns.removeWhere((MoneyTransaction t) => t.id == id);
    notifyListeners();
    _repo.deleteTransaction(id);
  }

  void restoreTransaction(MoneyTransaction txn) {
    _txns.add(txn);
    notifyListeners();
    _repo.saveTransaction(txn);
  }

  // ---- Liabilities ----------------------------------------------------------
  void addLiability(Liability liability) {
    _liabilities.add(liability);
    notifyListeners();
    _repo.saveLiability(liability);
    notifications.scheduleLiabilityReminders(liability);
  }

  void updateLiability(Liability liability) {
    final int i = _liabilities.indexWhere((Liability l) => l.id == liability.id);
    if (i == -1) return;
    _liabilities[i] = liability;
    notifyListeners();
    _repo.saveLiability(liability);
    notifications.scheduleLiabilityReminders(liability); // reschedules
  }

  void deleteLiability(String id) {
    _liabilities.removeWhere((Liability l) => l.id == id);
    notifyListeners();
    _repo.deleteLiability(id);
    notifications.cancelLiabilityReminders(id);
  }

  // ---- Planned (upcoming) entries -------------------------------------------
  void addPlanned(PlannedEntry entry) {
    _planned.add(entry);
    notifyListeners();
    _repo.savePlanned(entry);
  }

  void updatePlanned(PlannedEntry entry) {
    final int i = _planned.indexWhere((PlannedEntry p) => p.id == entry.id);
    if (i == -1) return;
    _planned[i] = entry;
    notifyListeners();
    _repo.savePlanned(entry);
  }

  void deletePlanned(String id) {
    _planned.removeWhere((PlannedEntry p) => p.id == id);
    notifyListeners();
    _repo.deletePlanned(id);
  }

  /// Re-inserts a removed plan (used for undo).
  void restorePlanned(PlannedEntry entry) {
    _planned.add(entry);
    notifyListeners();
    _repo.savePlanned(entry);
  }

  /// Marks a plan as having happened: records it as a real transaction (dated
  /// now) and removes it from the upcoming list.
  void settlePlanned(PlannedEntry entry) {
    addTransaction(entry.toTransaction());
    deletePlanned(entry.id);
  }
}

/// Exposes a [FinanceStore] to the widget tree.
class FinanceScope extends InheritedNotifier<FinanceStore> {
  const FinanceScope({
    super.key,
    required FinanceStore store,
    required super.child,
  }) : super(notifier: store);

  static FinanceStore of(BuildContext context) {
    final FinanceScope? scope =
        context.dependOnInheritedWidgetOfExactType<FinanceScope>();
    assert(scope?.notifier != null, 'No FinanceScope found in context');
    return scope!.notifier!;
  }
}

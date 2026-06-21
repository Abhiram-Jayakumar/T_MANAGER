import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/liability.dart';
import '../models/money.dart';
import '../models/planned_entry.dart';
import 'finance_repository.dart';

/// Cloud Firestore implementation of [FinanceRepository], scoped to one user.
///
/// Layout:
///   users/{uid}/transactions/{txnId}
///   users/{uid}/liabilities/{liabilityId}
class FirestoreFinanceRepository implements FinanceRepository {
  FirestoreFinanceRepository({required this.userId, FirebaseFirestore? firestore})
      : _injected = firestore;

  final String userId;
  final FirebaseFirestore? _injected;

  // Lazy so constructing the repo never touches FirebaseFirestore.instance.
  FirebaseFirestore get _db => _injected ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _txns =>
      _db.collection('users').doc(userId).collection('transactions');

  CollectionReference<Map<String, dynamic>> get _liabilities =>
      _db.collection('users').doc(userId).collection('liabilities');

  CollectionReference<Map<String, dynamic>> get _planned =>
      _db.collection('users').doc(userId).collection('planned');

  // ---- Transactions ---------------------------------------------------------
  @override
  Future<List<MoneyTransaction>> loadTransactions() async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _txns.orderBy('date', descending: true).get();
    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
      final Map<String, dynamic> data = d.data();
      return MoneyTransaction(
        id: d.id,
        title: (data['title'] as String?) ?? '',
        amount: (data['amount'] as num?)?.toDouble() ?? 0,
        category: TxnCategory.values.asNameMap()[data['category']] ??
            TxnCategory.other,
        date: (data['date'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> saveTransaction(MoneyTransaction txn) async {
    await _txns.doc(txn.id).set(<String, dynamic>{
      'title': txn.title,
      'amount': txn.amount,
      'category': txn.category.name,
      'date': Timestamp.fromDate(txn.date),
    });
  }

  @override
  Future<void> deleteTransaction(String id) => _txns.doc(id).delete();

  // ---- Liabilities ----------------------------------------------------------
  @override
  Future<List<Liability>> loadLiabilities() async {
    final QuerySnapshot<Map<String, dynamic>> snap = await _liabilities.get();
    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
      final Map<String, dynamic> data = d.data();
      return Liability(
        id: d.id,
        name: (data['name'] as String?) ?? '',
        type: LiabilityType.values.asNameMap()[data['type']] ??
            LiabilityType.other,
        balance: (data['balance'] as num?)?.toDouble() ?? 0,
        emiAmount: (data['emiAmount'] as num?)?.toDouble() ?? 0,
        interestRate: (data['interestRate'] as num?)?.toDouble() ?? 0,
        dueDay: (data['dueDay'] as num?)?.toInt() ?? 1,
        principal: (data['principal'] as num?)?.toDouble(),
        termMonths: (data['termMonths'] as num?)?.toInt(),
        paidMonths: (data['paidMonths'] as num?)?.toInt(),
      );
    }).toList();
  }

  @override
  Future<void> saveLiability(Liability liability) async {
    await _liabilities.doc(liability.id).set(<String, dynamic>{
      'name': liability.name,
      'type': liability.type.name,
      'balance': liability.balance,
      'emiAmount': liability.emiAmount,
      'interestRate': liability.interestRate,
      'dueDay': liability.dueDay,
      'principal': liability.principal,
      'termMonths': liability.termMonths,
      'paidMonths': liability.paidMonths,
    });
  }

  @override
  Future<void> deleteLiability(String id) => _liabilities.doc(id).delete();

  // ---- Planned (upcoming) entries -------------------------------------------
  @override
  Future<List<PlannedEntry>> loadPlanned() async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _planned.orderBy('dueDate').get();
    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
      final Map<String, dynamic> data = d.data();
      return PlannedEntry(
        id: d.id,
        title: (data['title'] as String?) ?? '',
        amount: (data['amount'] as num?)?.toDouble() ?? 0,
        category: TxnCategory.values.asNameMap()[data['category']] ??
            TxnCategory.other,
        dueDate: (data['dueDate'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> savePlanned(PlannedEntry entry) async {
    await _planned.doc(entry.id).set(<String, dynamic>{
      'title': entry.title,
      'amount': entry.amount,
      'category': entry.category.name,
      'dueDate': Timestamp.fromDate(entry.dueDate),
    });
  }

  @override
  Future<void> deletePlanned(String id) => _planned.doc(id).delete();
}

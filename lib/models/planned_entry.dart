import 'package:flutter/foundation.dart';

import 'money.dart';

/// A planned future income or expense — something the user knows is coming
/// (next month's salary credit, a bike service, an annual subscription). Feeds
/// the upcoming-month forecast and the AI so next month is clear ahead of time.
@immutable
class PlannedEntry {
  const PlannedEntry({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.dueDate,
  });

  final String id;
  final String title;
  final double amount;
  final TxnCategory category;

  /// When the money is expected to move.
  final DateTime dueDate;

  TxnType get type => category.type;
  bool get isIncome => type == TxnType.income;

  /// Signed value for forecast math (income positive, expense negative).
  double get signedAmount => isIncome ? amount : -amount;

  /// Turns this plan into a real transaction (used when it actually happens).
  MoneyTransaction toTransaction({DateTime? on}) => MoneyTransaction(
        id: 'x${DateTime.now().microsecondsSinceEpoch}',
        title: title,
        amount: amount,
        category: category,
        date: on ?? DateTime.now(),
      );

  PlannedEntry copyWith({
    String? title,
    double? amount,
    TxnCategory? category,
    DateTime? dueDate,
  }) {
    return PlannedEntry(
      id: id,
      title: title ?? this.title,
      amount: amount ?? this.amount,
      category: category ?? this.category,
      dueDate: dueDate ?? this.dueDate,
    );
  }
}

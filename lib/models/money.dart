import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Whether a transaction adds to or subtracts from cash flow.
enum TxnType { income, expense }

/// Spending / earning category with a representative glyph + tint.
enum TxnCategory {
  salary('Salary', TxnType.income, Icons.payments_outlined, AppColors.success, Color(0xFFE3F5EC)),
  freelance('Freelance', TxnType.income, Icons.laptop_mac_rounded, AppColors.info, Color(0xFFE4EEFD)),
  investment('Investments', TxnType.income, Icons.trending_up_rounded, AppColors.brand, Color(0xFFEDE8FF)),
  food('Food', TxnType.expense, Icons.restaurant_rounded, AppColors.warning, Color(0xFFFBF0DC)),
  petrol('Petrol', TxnType.expense, Icons.local_gas_station_outlined, AppColors.info, Color(0xFFE4EEFD)),
  entertainment('Entertainment', TxnType.expense, Icons.movie_outlined, AppColors.brand, Color(0xFFEDE8FF)),
  household('Household', TxnType.expense, Icons.house_outlined, AppColors.success, Color(0xFFE3F5EC)),
  rent('Rent', TxnType.expense, Icons.home_outlined, AppColors.brand, Color(0xFFEDE8FF)),
  transport('Transport', TxnType.expense, Icons.directions_car_outlined, AppColors.info, Color(0xFFE4EEFD)),
  shopping('Shopping', TxnType.expense, Icons.shopping_bag_outlined, AppColors.danger, Color(0xFFFBE6E7)),
  bills('Bills', TxnType.expense, Icons.receipt_long_outlined, AppColors.warning, Color(0xFFFBF0DC)),
  other('Other', TxnType.expense, Icons.category_outlined, Color(0xFF8E8A99), Color(0xFFEFEDE7));

  const TxnCategory(this.label, this.type, this.icon, this.color, this.tint);

  final String label;
  final TxnType type;
  final IconData icon;
  final Color color;
  final Color tint;

  static List<TxnCategory> ofType(TxnType type) =>
      values.where((TxnCategory c) => c.type == type).toList();
}

/// A single income or expense entry.
@immutable
class MoneyTransaction {
  const MoneyTransaction({
    required this.id,
    required this.title,
    required this.amount,
    required this.category,
    required this.date,
  });

  final String id;
  final String title;
  final double amount;
  final TxnCategory category;
  final DateTime date;

  TxnType get type => category.type;
  bool get isIncome => type == TxnType.income;

  /// Signed value for cash-flow math (income positive, expense negative).
  double get signedAmount => isIncome ? amount : -amount;
}

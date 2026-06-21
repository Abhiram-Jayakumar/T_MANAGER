import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// Kind of debt, with an icon for the list UI.
enum LiabilityType {
  personal('Personal loan', Icons.account_balance_outlined),
  creditCard('Credit card', Icons.credit_card_rounded),
  home('Home loan', Icons.home_work_outlined),
  vehicle('Vehicle loan', Icons.directions_car_filled_outlined),
  education('Education loan', Icons.school_outlined),
  other('Other debt', Icons.request_quote_outlined);

  const LiabilityType(this.label, this.icon);

  final String label;
  final IconData icon;
}

/// A debt the user is paying down (loan, credit card, etc.).
@immutable
class Liability {
  const Liability({
    required this.id,
    required this.name,
    required this.type,
    required this.balance,
    required this.emiAmount,
    required this.interestRate,
    required this.dueDay,
    this.principal,
    this.termMonths,
    this.paidMonths,
  });

  final String id;
  final String name;
  final LiabilityType type;

  /// Remaining outstanding balance.
  final double balance;
  final double emiAmount;

  /// Annual interest rate as a percentage (e.g. 18.5).
  final double interestRate;

  /// Day of month the EMI is due (1–28).
  final int dueDay;

  /// Original loan amount, if known (for progress display).
  final double? principal;

  /// Total repayment tenure in months (e.g. a 5-year loan = 60), if known.
  final int? termMonths;

  /// EMIs already paid before this loan was added to the app (e.g. 8), if known.
  final int? paidMonths;

  /// Tenure expressed in (possibly fractional) years, or null if not set.
  double? get termYears =>
      termMonths == null ? null : termMonths! / 12;

  /// EMIs still remaining on the schedule, when the tenure is known.
  int? get remainingMonths => termMonths == null
      ? null
      : (termMonths! - (paidMonths ?? 0)).clamp(0, termMonths!);

  /// Fraction paid off (0..1) when the principal is known.
  double? get paidFraction {
    if (principal == null || principal! <= 0) return null;
    return ((principal! - balance) / principal!).clamp(0, 1);
  }

  /// Repayment progress (0..1) for the list bar. Prefers the EMIs-paid /
  /// tenure ratio (works even when the original principal is unknown), then
  /// falls back to principal-vs-balance.
  double? get progressFraction {
    if (termMonths != null && termMonths! > 0 && paidMonths != null) {
      return (paidMonths! / termMonths!).clamp(0, 1).toDouble();
    }
    return paidFraction;
  }

  /// Next due date based on [dueDay], relative to [from].
  DateTime nextDueDate([DateTime? from]) {
    final DateTime now = from ?? DateTime.now();
    final int day = dueDay.clamp(1, 28);
    DateTime candidate = DateTime(now.year, now.month, day);
    if (!candidate.isAfter(now)) {
      candidate = DateTime(now.year, now.month + 1, day);
    }
    return candidate;
  }

  /// Status color cue based on how close the due date is.
  Color urgencyColor([DateTime? from]) {
    final int days = nextDueDate(from).difference(from ?? DateTime.now()).inDays;
    if (days <= 1) return AppColors.danger;
    if (days <= 3) return AppColors.warning;
    return AppColors.textSecondary;
  }
}

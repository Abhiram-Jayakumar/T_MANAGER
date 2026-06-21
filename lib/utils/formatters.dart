import 'package:intl/intl.dart';

/// Shared, locale-aware formatting helpers.
abstract final class Formatters {
  Formatters._();

  static final NumberFormat _currency = NumberFormat.currency(
    locale: 'en_IN',
    symbol: '₹',
    decimalDigits: 0,
  );

  /// e.g. `₹6,200` (Indian lakh/crore grouping, e.g. `₹1,20,000`).
  static String money(num value) => _currency.format(value);

  /// e.g. `12 Jun`.
  static String shortDate(DateTime d) => DateFormat('d MMM').format(d);

  /// e.g. `June 2026` — used for the month selector.
  static String monthYear(DateTime d) => DateFormat('MMMM yyyy').format(d);

  /// Relative future label, e.g. "in 3 days", "Today", "Tomorrow".
  static String dueInDays(DateTime date, [DateTime? from]) {
    final DateTime base = from ?? DateTime.now();
    final int days = DateTime(date.year, date.month, date.day)
        .difference(DateTime(base.year, base.month, base.day))
        .inDays;
    if (days <= 0) return 'Today';
    if (days == 1) return 'Tomorrow';
    return 'in $days days';
  }

  /// Relative due label, e.g. "in 2h", "in 30m", "Overdue".
  static String dueLabel(DateTime due) {
    final Duration diff = due.difference(DateTime.now());
    if (diff.isNegative) return 'Overdue';
    if (diff.inMinutes < 60) return 'in ${diff.inMinutes}m';
    if (diff.inHours < 24) return 'in ${diff.inHours}h';
    return 'in ${diff.inDays}d';
  }

  /// Minutes → compact "2h 25m" / "45m".
  static String duration(int minutes) {
    final int h = minutes ~/ 60;
    final int m = minutes % 60;
    if (h == 0) return '${m}m';
    if (m == 0) return '${h}h';
    return '${h}h ${m}m';
  }

  /// Live timer display: "MM:SS" under an hour, otherwise "H:MM:SS".
  static String stopwatch(Duration d) {
    final int h = d.inHours;
    final String mm = (d.inMinutes % 60).toString().padLeft(2, '0');
    final String ss = (d.inSeconds % 60).toString().padLeft(2, '0');
    return h == 0 ? '$mm:$ss' : '$h:$mm:$ss';
  }
}

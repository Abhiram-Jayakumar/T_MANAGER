import 'dart:convert';

import '../models/liability.dart';
import '../models/planned_entry.dart';
import '../models/task.dart';
import '../utils/finance_stats.dart';
import '../utils/gamification_stats.dart';
import '../utils/productivity_stats.dart';
import 'ai_service.dart';

/// Shared prompt builders + response parsing, reused by every [AiService]
/// implementation (Groq, …) so the wording stays identical.
abstract final class AiPrompts {
  AiPrompts._();

  /// Optional "what the AI knows about the user" block, from [AiMemoryStore].
  static String _memoryBlock(String? memory) =>
      (memory == null || memory.trim().isEmpty)
          ? ''
          : '\nWhat you know about this user (in their own words):\n$memory\n';

  /// Current + past finance picture shared by advice, report and chat prompts.
  static String financeContext(FinanceStats fin) {
    final String cats = fin.topExpenses.isEmpty
        ? 'nothing logged yet'
        : fin.topExpenses
            .map((CategorySpend c) => '${c.category.label} ₹${c.amount.round()}')
            .join(', ');
    final String history = fin.recentMonths
        .map((MonthlyFinance m) =>
            '${m.monthAbbrev} +₹${m.income.round()}/-₹${m.expense.round()}=₹${m.savings.round()}')
        .join('; ');
    final Iterable<UpcomingMonth> active =
        fin.upcoming.where((UpcomingMonth m) => m.hasActivity);
    final String upcoming = active.isEmpty
        ? 'None flagged yet.'
        : active.map((UpcomingMonth m) {
            final String items = m.entries.isEmpty
                ? ''
                : ' [${m.entries.map((PlannedEntry e) => '${e.title} ${e.isIncome ? '+' : '-'}₹${e.amount.round()}').join(', ')}]'; // ignore: lines_longer_than_80_chars
            return '${m.monthAbbrev}: planned in ₹${m.plannedIncome.round()}, out ₹${m.totalOut.round()} (incl. EMIs ₹${m.emiDue.round()}), net ₹${m.net.round()}$items';
          }).join('\n');
    return '''
This month: income ₹${fin.monthIncome.round()}, expenses ₹${fin.monthExpense.round()}, saved ₹${fin.monthSavings.round()} (${fin.savingsRatePercent}% rate).
This month's spend by category: $cats.
Total debt ₹${fin.totalDebt.round()}, total EMI ₹${fin.totalEmi.round()}/mo. Avg monthly savings ₹${fin.avgMonthlySavings.round()}.
Past 6 months (income/expense/savings): $history.
Upcoming (planned + recurring EMIs):
$upcoming''';
  }

  static String _debtLines(List<Liability> liabilities) => liabilities.isEmpty
      ? 'No tracked liabilities.'
      : liabilities
          .map((Liability l) =>
              '- ${l.name}: balance ₹${l.balance.round()}, EMI ₹${l.emiAmount.round()}/mo, ${l.interestRate}% APR')
          .join('\n');

  static String coach(ProductivityStats prod, FinanceStats fin,
          {String? memory}) =>
      '''
You are a warm, sharp productivity coach inside a personal app. Using the data
below, write 2-3 short sentences of personalized insight plus one concrete
nudge. Be specific and encouraging. Plain text only (no markdown, no lists).

Today: ${prod.tasksCompletedToday}/${prod.tasksPlannedToday} tasks done, ${prod.focusMinutesToday} min focused.
This week: ${prod.focusMinutesWeek} min focused. Avg task time: ${prod.avgCompletionMinutes} min.
Money this month: income ₹${fin.monthIncome.round()}, expenses ₹${fin.monthExpense.round()}, saved ₹${fin.monthSavings.round()} (${fin.savingsRatePercent}% rate). Total debt ₹${fin.totalDebt.round()}.
${_memoryBlock(memory)}''';

  static String advice(FinanceStats fin, List<Liability> liabilities,
      {String? memory}) {
    return '''
You are a pragmatic personal finance advisor. Use the current AND past data to
give a concise plan: (1) which debt to prioritize and why, (2) two or three
specific, realistic money moves tailored to their spending and trend. Reference
their categories and how the last months changed. Keep it under 130 words. Plain
text, short lines, no markdown headers.

${financeContext(fin)}
Liabilities:
${_debtLines(liabilities)}
${_memoryBlock(memory)}''';
  }

  static String report(
    ReportPeriod period,
    ProductivityStats prod,
    FinanceStats fin,
    GamificationStats game, {
    String? memory,
  }) {
    final MonthlyFocus month = prod.monthly.last;
    return '''
You are an insightful productivity & finance analyst writing a ${period.label.toLowerCase()} report inside a personal app.
Write a concise, motivating narrative review of the user's ${period.window} (3-5 short sentences) that draws on both current and past data, then a line starting with "Action plan:" followed by 2-3 specific, realistic next steps separated by " · ".
Be warm and specific. Focus on the ${period.window} window but use the wider trend. Plain text only — no markdown headers, no bullet characters.

Today: ${prod.tasksCompletedToday}/${prod.tasksPlannedToday} tasks done, ${prod.focusMinutesToday} min focused.
This week: ${prod.focusMinutesWeek} min focused. Avg task time: ${prod.avgCompletionMinutes} min.
This month: ${month.minutes} min focused, ${month.tasksCompleted} tasks completed.
Momentum: ${game.streakDays}-day streak, level ${game.level.label}, ${game.points} points.
${financeContext(fin)}
${_memoryBlock(memory)}''';
  }

  /// System prompt for the interactive AI assistant. Establishes the persona,
  /// grounds it in the user's memory + current/past finances + productivity, and
  /// asks it to be conversational — clarifying questions before big advice.
  static String chatSystem(
    ProductivityStats prod,
    FinanceStats fin,
    List<Liability> liabilities, {
    String? memory,
  }) {
    return '''
You are the user's personal AI advisor inside T-Manager, a productivity + finance app. You are warm, sharp and practical, and you speak directly to the user ("you").

Your job: help them understand their wealth and progress and give grounded financial and productivity advice. Always reason from the data below and from what you remember about them. When something important is missing (their goals, income stability, savings target, risk appetite, big upcoming costs), ASK one short clarifying question before giving heavy advice — be genuinely interactive. Keep replies concise (usually under 120 words) and plain text (no markdown headers).

If the user states a durable fact about their wealth, goals or preferences, acknowledge it so they can save it to memory.

=== Productivity snapshot ===
Today: ${prod.tasksCompletedToday}/${prod.tasksPlannedToday} tasks done, ${prod.focusMinutesToday} min focused. This week: ${prod.focusMinutesWeek} min.

=== Finances ===
${financeContext(fin)}
Liabilities:
${_debtLines(liabilities)}
${_memoryBlock(memory)}''';
  }

  static String task(String title) => '''
A user is creating a task titled: "$title".
Return ONLY a JSON object with these fields:
- "priority": one of "low","medium","high","critical"
- "durationMinutes": integer estimate of focused minutes (5-240)
- "reminder": one of "none","onTime","min5","min15","min30","hour1","day1"
- "note": a <=12 word tip for doing it well
''';

  /// Parses the task-suggestion JSON returned by a model. Tolerates extra prose
  /// by extracting the first {...} block.
  static TaskSuggestion parseTaskSuggestion(String raw) {
    final int start = raw.indexOf('{');
    final int end = raw.lastIndexOf('}');
    if (start == -1 || end <= start) {
      throw const AiException('Could not read the AI suggestion. Try again.');
    }
    final Map<String, dynamic> data =
        jsonDecode(raw.substring(start, end + 1)) as Map<String, dynamic>;
    return TaskSuggestion(
      priority: TaskPriority.values.asNameMap()[data['priority']],
      durationMinutes: (data['durationMinutes'] as num?)?.toInt(),
      reminder: TaskReminder.values.asNameMap()[data['reminder']],
      note: data['note'] as String?,
    );
  }
}

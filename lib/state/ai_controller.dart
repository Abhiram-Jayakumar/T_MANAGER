import 'package:flutter/widgets.dart';

import '../models/liability.dart';
import '../services/ai_service.dart';
import '../utils/finance_stats.dart';
import '../utils/gamification_stats.dart';
import '../utils/productivity_stats.dart';

enum AiStatus { idle, loading, done, error }

/// Holds AI request state (coach insight + financial advice) so results persist
/// across rebuilds / tab switches. Wraps an [AiService].
class AiController extends ChangeNotifier {
  AiController(this._ai);

  final AiService _ai;

  bool get isConfigured => _ai.isConfigured;

  AiStatus coachStatus = AiStatus.idle;
  String coachText = '';

  AiStatus adviceStatus = AiStatus.idle;
  String adviceText = '';

  AiStatus reportStatus = AiStatus.idle;
  String reportText = '';
  ReportPeriod reportPeriod = ReportPeriod.weekly;

  Future<void> generateCoach(ProductivityStats prod, FinanceStats fin,
      {String? memory}) async {
    coachStatus = AiStatus.loading;
    notifyListeners();
    try {
      coachText = await _ai.coachInsight(prod, fin, memory: memory);
      coachStatus = AiStatus.done;
    } catch (e) {
      coachText = e is AiException ? e.message : 'AI request failed.';
      coachStatus = AiStatus.error;
    }
    notifyListeners();
  }

  Future<void> generateAdvice(FinanceStats fin, List<Liability> liabilities,
      {String? memory}) async {
    adviceStatus = AiStatus.loading;
    notifyListeners();
    try {
      adviceText = await _ai.financialAdvice(fin, liabilities, memory: memory);
      adviceStatus = AiStatus.done;
    } catch (e) {
      adviceText = e is AiException ? e.message : 'AI request failed.';
      adviceStatus = AiStatus.error;
    }
    notifyListeners();
  }

  Future<void> generateReport(
    ReportPeriod period,
    ProductivityStats prod,
    FinanceStats fin,
    GamificationStats game, {
    String? memory,
  }) async {
    reportPeriod = period;
    reportStatus = AiStatus.loading;
    notifyListeners();
    try {
      reportText =
          await _ai.productivityReport(period, prod, fin, game, memory: memory);
      reportStatus = AiStatus.done;
    } catch (e) {
      reportText = e is AiException ? e.message : 'AI request failed.';
      reportStatus = AiStatus.error;
    }
    notifyListeners();
  }

  /// Interactive chat passthrough; rethrows [AiException] for the caller. The
  /// chat screen owns the message list, so this controller stays stateless for
  /// chat (results aren't cached across screen visits).
  Future<String> chat(String systemPrompt, List<AiChatMessage> history) =>
      _ai.chat(systemPrompt, history);

  /// Used by the task editor; rethrows [AiException] for the caller to show.
  Future<TaskSuggestion> suggestTask(String title) => _ai.suggestTask(title);
}

/// Exposes an [AiController] to the widget tree.
class AiScope extends InheritedNotifier<AiController> {
  const AiScope({
    super.key,
    required AiController controller,
    required super.child,
  }) : super(notifier: controller);

  static AiController of(BuildContext context) {
    final AiScope? scope =
        context.dependOnInheritedWidgetOfExactType<AiScope>();
    assert(scope?.notifier != null, 'No AiScope found in context');
    return scope!.notifier!;
  }
}

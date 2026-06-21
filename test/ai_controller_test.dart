import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/models/liability.dart';
import 'package:t_manager/models/money.dart';
import 'package:t_manager/services/ai_service.dart';
import 'package:t_manager/state/ai_controller.dart';
import 'package:t_manager/utils/finance_stats.dart';
import 'package:t_manager/utils/gamification_stats.dart';
import 'package:t_manager/utils/productivity_stats.dart';

class _FakeAi implements AiService {
  _FakeAi({this.fail = false});
  final bool fail;

  @override
  bool get isConfigured => true;

  @override
  Future<String> coachInsight(ProductivityStats p, FinanceStats f,
      {String? memory}) async {
    if (fail) throw const AiException('boom');
    return 'Nice focus today!';
  }

  @override
  Future<String> financialAdvice(FinanceStats f, List<Liability> l,
      {String? memory}) async {
    if (fail) throw const AiException('boom');
    return 'Pay the highest-rate debt first.';
  }

  @override
  Future<String> productivityReport(
    ReportPeriod period,
    ProductivityStats p,
    FinanceStats f,
    GamificationStats g, {
    String? memory,
  }) async {
    if (fail) throw const AiException('boom');
    return '${period.label} report ready.';
  }

  @override
  Future<String> chat(String systemPrompt, List<AiChatMessage> history) async {
    if (fail) throw const AiException('boom');
    return 'Tell me your savings goal and I\'ll tailor a plan.';
  }

  @override
  Future<TaskSuggestion> suggestTask(String title) async =>
      const TaskSuggestion(durationMinutes: 30);
}

void main() {
  final ProductivityStats prod =
      ProductivityStats.from(const <Never>[], const <Never>[]);
  final FinanceStats fin =
      FinanceStats.from(const <MoneyTransaction>[], const <Liability>[]);
  final GamificationStats game = GamificationStats.from(
    tasks: const <Never>[],
    sessions: const <Never>[],
    finance: fin,
  );

  test('NoopAiService is not configured and throws', () async {
    const NoopAiService noop = NoopAiService();
    expect(noop.isConfigured, isFalse);
    expect(() => noop.coachInsight(prod, fin), throwsA(isA<AiException>()));
  });

  test('generateCoach transitions idle -> done with text', () async {
    final AiController c = AiController(_FakeAi());
    expect(c.coachStatus, AiStatus.idle);
    await c.generateCoach(prod, fin);
    expect(c.coachStatus, AiStatus.done);
    expect(c.coachText, 'Nice focus today!');
  });

  test('generateAdvice surfaces errors as error status + message', () async {
    final AiController c = AiController(_FakeAi(fail: true));
    await c.generateAdvice(fin, const <Liability>[]);
    expect(c.adviceStatus, AiStatus.error);
    expect(c.adviceText, 'boom');
  });

  test('generateReport records the period and produces text', () async {
    final AiController c = AiController(_FakeAi());
    expect(c.reportStatus, AiStatus.idle);
    await c.generateReport(ReportPeriod.monthly, prod, fin, game);
    expect(c.reportStatus, AiStatus.done);
    expect(c.reportPeriod, ReportPeriod.monthly);
    expect(c.reportText, 'Monthly report ready.');
  });

  test('generateReport surfaces errors', () async {
    final AiController c = AiController(_FakeAi(fail: true));
    await c.generateReport(ReportPeriod.daily, prod, fin, game);
    expect(c.reportStatus, AiStatus.error);
    expect(c.reportText, 'boom');
  });

  test('chat passes through to the service', () async {
    final AiController c = AiController(_FakeAi());
    final String reply = await c.chat('system', const <AiChatMessage>[
      AiChatMessage(role: ChatRole.user, content: 'hi'),
    ]);
    expect(reply, contains('savings goal'));
  });
}

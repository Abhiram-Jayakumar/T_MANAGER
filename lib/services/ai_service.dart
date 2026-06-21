import '../models/liability.dart';
import '../models/task.dart';
import '../utils/finance_stats.dart';
import '../utils/gamification_stats.dart';
import '../utils/productivity_stats.dart';

/// Thrown on AI failures with a user-facing [message].
class AiException implements Exception {
  const AiException(this.message);
  final String message;
  @override
  String toString() => 'AiException: $message';
}

/// Maps a raw provider error to a short, user-facing message. Shared by all
/// [AiService] implementations.
String aiFriendlyError(Object e) {
  final String s = e.toString().toLowerCase();
  if (s.contains('api key') || s.contains('api_key') || s.contains('401') ||
      s.contains('unauthor')) {
    return 'Invalid AI API key.';
  }
  if (s.contains('429') || s.contains('quota') || s.contains('rate')) {
    return 'AI rate limit reached. Try again in a moment.';
  }
  if (s.contains('socket') || s.contains('network') || s.contains('failed host') ||
      s.contains('timed out')) {
    return 'Network error. Check your connection.';
  }
  return 'AI request failed. Please try again.';
}

/// Time window for an AI-generated narrative report.
enum ReportPeriod {
  daily('Daily', 'today'),
  weekly('Weekly', 'this week'),
  monthly('Monthly', 'this month');

  const ReportPeriod(this.label, this.window);

  final String label;

  /// Human phrase used inside the prompt, e.g. "this week".
  final String window;
}

/// Who sent a chat message.
enum ChatRole { user, assistant }

/// One turn in an interactive AI conversation.
class AiChatMessage {
  const AiChatMessage({required this.role, required this.content});

  final ChatRole role;
  final String content;

  bool get isUser => role == ChatRole.user;
}

/// AI's suggested task fields, returned from [AiService.suggestTask].
class TaskSuggestion {
  const TaskSuggestion({
    this.priority,
    this.durationMinutes,
    this.reminder,
    this.note,
  });

  final TaskPriority? priority;
  final int? durationMinutes;
  final TaskReminder? reminder;
  final String? note;
}

/// Provider-agnostic AI contract. [GroqAiService] implements it with Groq's
/// free API; [NoopAiService] is used when no key is configured.
abstract interface class AiService {
  /// True when an API key is present and AI features should be offered.
  bool get isConfigured;

  /// A short, personalized productivity-coach insight from the user's data.
  /// [memory] is the user's durable context block (may be empty/null).
  Future<String> coachInsight(ProductivityStats prod, FinanceStats fin,
      {String? memory});

  /// Debt-payoff strategy + money recommendations from the user's finances.
  Future<String> financialAdvice(FinanceStats fin, List<Liability> liabilities,
      {String? memory});

  /// A narrative daily/weekly/monthly report + action plan from the user's
  /// productivity, gamification and finance data.
  Future<String> productivityReport(
    ReportPeriod period,
    ProductivityStats prod,
    FinanceStats fin,
    GamificationStats game, {
    String? memory,
  });

  /// Continues an interactive conversation. [systemPrompt] grounds the
  /// assistant (built by `AiPrompts.chatSystem`); [history] is the turns so far,
  /// ending with the latest user message.
  Future<String> chat(String systemPrompt, List<AiChatMessage> history);

  /// Suggested priority / duration / reminder for a task title.
  Future<TaskSuggestion> suggestTask(String title);
}

/// Disabled implementation — used when GROQ_API_KEY isn't set.
class NoopAiService implements AiService {
  const NoopAiService();

  @override
  bool get isConfigured => false;

  static const AiException _notConfigured =
      AiException('AI is not configured. Add a Groq API key to enable it.');

  @override
  Future<String> coachInsight(ProductivityStats prod, FinanceStats fin,
          {String? memory}) async =>
      throw _notConfigured;

  @override
  Future<String> financialAdvice(
          FinanceStats fin, List<Liability> liabilities,
          {String? memory}) async =>
      throw _notConfigured;

  @override
  Future<String> productivityReport(
    ReportPeriod period,
    ProductivityStats prod,
    FinanceStats fin,
    GamificationStats game, {
    String? memory,
  }) async =>
      throw _notConfigured;

  @override
  Future<String> chat(String systemPrompt, List<AiChatMessage> history) async =>
      throw _notConfigured;

  @override
  Future<TaskSuggestion> suggestTask(String title) async => throw _notConfigured;
}

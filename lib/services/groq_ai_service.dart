// Private fields are set from named params in the constructor; named params
// can't be private initializing formals, so this lint doesn't apply here.
// ignore_for_file: prefer_initializing_formals
import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/liability.dart';
import '../utils/finance_stats.dart';
import '../utils/gamification_stats.dart';
import '../utils/productivity_stats.dart';
import 'ai_prompts.dart';
import 'ai_service.dart';

/// [AiService] backed by Groq's free, OpenAI-compatible chat API.
/// No billing / credit card required.
class GroqAiService implements AiService {
  GroqAiService({
    required String apiKey,
    String model = 'llama-3.3-70b-versatile',
    http.Client? client,
  })  : _apiKey = apiKey,
        _model = model,
        _client = client ?? http.Client();

  final String _apiKey;
  final String _model;
  final http.Client _client;

  static final Uri _endpoint =
      Uri.parse('https://api.groq.com/openai/v1/chat/completions');

  @override
  bool get isConfigured => true;

  Future<String> _chat(String prompt, {bool json = false}) =>
      _complete(<Map<String, String>>[
        <String, String>{'role': 'user', 'content': prompt},
      ], json: json);

  Future<String> _complete(List<Map<String, String>> messages,
      {bool json = false}) async {
    try {
      final http.Response res = await _client
          .post(
            _endpoint,
            headers: <String, String>{
              'Authorization': 'Bearer $_apiKey',
              'Content-Type': 'application/json',
            },
            body: jsonEncode(<String, dynamic>{
              'model': _model,
              'temperature': json ? 0.2 : 0.7,
              if (json) 'response_format': <String, String>{'type': 'json_object'},
              'messages': messages,
            }),
          )
          .timeout(const Duration(seconds: 30));

      if (res.statusCode != 200) {
        throw AiException(aiFriendlyError('${res.statusCode} ${res.body}'));
      }
      final Map<String, dynamic> data =
          jsonDecode(res.body) as Map<String, dynamic>;
      final String? content = (data['choices'] as List<dynamic>?)
          ?.cast<Map<String, dynamic>>()
          .first['message']?['content'] as String?;
      if (content == null || content.trim().isEmpty) {
        throw const AiException('The AI returned an empty response.');
      }
      return content.trim();
    } on AiException {
      rethrow;
    } catch (e) {
      throw AiException(aiFriendlyError(e));
    }
  }

  @override
  Future<String> coachInsight(ProductivityStats prod, FinanceStats fin,
          {String? memory}) =>
      _chat(AiPrompts.coach(prod, fin, memory: memory));

  @override
  Future<String> financialAdvice(
          FinanceStats fin, List<Liability> liabilities, {String? memory}) =>
      _chat(AiPrompts.advice(fin, liabilities, memory: memory));

  @override
  Future<String> productivityReport(
    ReportPeriod period,
    ProductivityStats prod,
    FinanceStats fin,
    GamificationStats game, {
    String? memory,
  }) =>
      _chat(AiPrompts.report(period, prod, fin, game, memory: memory));

  @override
  Future<String> chat(String systemPrompt, List<AiChatMessage> history) {
    final List<Map<String, String>> messages = <Map<String, String>>[
      <String, String>{'role': 'system', 'content': systemPrompt},
      for (final AiChatMessage m in history)
        <String, String>{
          'role': m.isUser ? 'user' : 'assistant',
          'content': m.content,
        },
    ];
    return _complete(messages);
  }

  @override
  Future<TaskSuggestion> suggestTask(String title) async {
    final String raw = await _chat(AiPrompts.task(title), json: true);
    return AiPrompts.parseTaskSuggestion(raw);
  }
}

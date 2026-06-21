import 'package:flutter/material.dart';

import '../../services/ai_prompts.dart';
import '../../services/ai_service.dart';
import '../../state/ai_controller.dart';
import '../../state/ai_memory_store.dart';
import '../../state/finance_store.dart';
import '../../state/task_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../utils/finance_stats.dart';
import '../../utils/productivity_stats.dart';
import 'ai_memory_screen.dart';

/// Interactive AI advisor. Grounds every reply in the user's memory + current
/// and past finances + productivity, and is encouraged to ask clarifying
/// questions so its decisions fit the user.
class AiAssistantScreen extends StatefulWidget {
  const AiAssistantScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const AiAssistantScreen());

  @override
  State<AiAssistantScreen> createState() => _AiAssistantScreenState();
}

class _AiAssistantScreenState extends State<AiAssistantScreen> {
  final List<AiChatMessage> _messages = <AiChatMessage>[];
  final TextEditingController _input = TextEditingController();
  final ScrollController _scroll = ScrollController();
  bool _sending = false;
  String? _error;

  @override
  void dispose() {
    _input.dispose();
    _scroll.dispose();
    super.dispose();
  }

  Future<void> _send() async {
    final String text = _input.text.trim();
    if (text.isEmpty || _sending) return;

    final AiController ai = AiScope.of(context);
    final TaskStore tasks = TaskScope.of(context);
    final FinanceStore finance = FinanceScope.of(context);
    final AiMemoryStore memory = AiMemoryScope.of(context);

    final ProductivityStats prod =
        ProductivityStats.from(tasks.tasks, tasks.sessions);
    final FinanceStats fin = FinanceStats.from(
        finance.transactions, finance.liabilities,
        planned: finance.planned);
    final String system = AiPrompts.chatSystem(
      prod,
      fin,
      finance.liabilities,
      memory: memory.contextString,
    );

    setState(() {
      _messages.add(AiChatMessage(role: ChatRole.user, content: text));
      _input.clear();
      _sending = true;
      _error = null;
    });
    _scrollToEnd();

    try {
      final String reply = await ai.chat(system, _messages);
      if (!mounted) return;
      setState(() {
        _messages.add(AiChatMessage(role: ChatRole.assistant, content: reply));
        _sending = false;
      });
      _scrollToEnd();
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _error = e is AiException ? e.message : 'AI request failed.';
        _sending = false;
      });
    }
  }

  void _scrollToEnd() {
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (_scroll.hasClients) {
        _scroll.animateTo(
          _scroll.position.maxScrollExtent + 120,
          duration: const Duration(milliseconds: 250),
          curve: Curves.easeOut,
        );
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final AiController ai = AiScope.of(context);
    final AiMemoryStore memory = AiMemoryScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('AI advisor'),
        titleTextStyle: Theme.of(context).textTheme.titleLarge,
        actions: <Widget>[
          IconButton(
            tooltip: 'AI memory',
            icon: Badge(
              isLabelVisible: memory.count > 0,
              label: Text('${memory.count}'),
              child: const Icon(Icons.psychology_outlined),
            ),
            onPressed: () => Navigator.of(context).push(AiMemoryScreen.route()),
          ),
        ],
      ),
      body: !ai.isConfigured
          ? const _NotConfigured()
          : Column(
              children: <Widget>[
                Expanded(
                  child: _messages.isEmpty
                      ? const _ChatIntro()
                      : ListView.builder(
                          controller: _scroll,
                          padding: const EdgeInsets.fromLTRB(AppSpacing.screenX,
                              AppSpacing.md, AppSpacing.screenX, AppSpacing.md),
                          itemCount: _messages.length,
                          itemBuilder: (BuildContext context, int i) =>
                              _Bubble(message: _messages[i], memory: memory),
                        ),
                ),
                if (_sending) const _TypingIndicator(),
                if (_error != null)
                  Padding(
                    padding: const EdgeInsets.symmetric(
                        horizontal: AppSpacing.screenX, vertical: AppSpacing.xs),
                    child: Text(_error!,
                        style: Theme.of(context)
                            .textTheme
                            .bodySmall
                            ?.copyWith(color: AppColors.danger)),
                  ),
                _Composer(
                  controller: _input,
                  sending: _sending,
                  onSend: _send,
                ),
              ],
            ),
    );
  }
}

class _Bubble extends StatelessWidget {
  const _Bubble({required this.message, required this.memory});

  final AiChatMessage message;
  final AiMemoryStore memory;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool isUser = message.isUser;
    return Align(
      alignment: isUser ? Alignment.centerRight : Alignment.centerLeft,
      child: Container(
        margin: const EdgeInsets.only(bottom: AppSpacing.sm),
        padding: const EdgeInsets.symmetric(
            horizontal: AppSpacing.md, vertical: AppSpacing.sm),
        constraints: BoxConstraints(
            maxWidth: MediaQuery.of(context).size.width * 0.82),
        decoration: BoxDecoration(
          color: isUser ? AppColors.ink : AppColors.surface,
          borderRadius: BorderRadius.only(
            topLeft: const Radius.circular(AppRadius.lg),
            topRight: const Radius.circular(AppRadius.lg),
            bottomLeft: Radius.circular(isUser ? AppRadius.lg : 4),
            bottomRight: Radius.circular(isUser ? 4 : AppRadius.lg),
          ),
          border: isUser ? null : Border.all(color: AppColors.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: <Widget>[
            Text(
              message.content,
              style: text.bodyMedium?.copyWith(
                color: isUser ? AppColors.onInk : AppColors.textPrimary,
                height: 1.45,
              ),
            ),
            if (!isUser)
              Padding(
                padding: const EdgeInsets.only(top: 6),
                child: InkWell(
                  onTap: () => AiMemoryScreen.addMemory(context, memory,
                      initialText: message.content),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: <Widget>[
                      Icon(Icons.bookmark_add_outlined,
                          size: 14, color: AppColors.brand),
                      const SizedBox(width: 4),
                      Text('Save to memory',
                          style: text.labelSmall?.copyWith(
                              color: AppColors.brand,
                              fontWeight: FontWeight.w700)),
                    ],
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }
}

class _Composer extends StatelessWidget {
  const _Composer({
    required this.controller,
    required this.sending,
    required this.onSend,
  });

  final TextEditingController controller;
  final bool sending;
  final VoidCallback onSend;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(AppSpacing.screenX, AppSpacing.xs,
            AppSpacing.screenX, AppSpacing.sm),
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: <Widget>[
            Expanded(
              child: TextField(
                controller: controller,
                minLines: 1,
                maxLines: 4,
                textCapitalization: TextCapitalization.sentences,
                onSubmitted: (_) => onSend(),
                decoration: const InputDecoration(
                  hintText: 'Ask about your money, goals, progress…',
                ),
              ),
            ),
            const SizedBox(width: AppSpacing.xs),
            Material(
              color: AppColors.ink,
              shape: const CircleBorder(),
              child: InkWell(
                onTap: sending ? null : onSend,
                customBorder: const CircleBorder(),
                child: SizedBox(
                  width: 48,
                  height: 48,
                  child: Icon(Icons.arrow_upward_rounded,
                      color: AppColors.onInk, size: 22),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _TypingIndicator extends StatelessWidget {
  const _TypingIndicator();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(
          horizontal: AppSpacing.screenX, vertical: AppSpacing.xs),
      child: Row(
        children: <Widget>[
          const SizedBox(
              width: 14,
              height: 14,
              child: CircularProgressIndicator(strokeWidth: 2)),
          const SizedBox(width: AppSpacing.sm),
          Text('Thinking…',
              style: Theme.of(context).textTheme.bodySmall),
        ],
      ),
    );
  }
}

class _ChatIntro extends StatelessWidget {
  const _ChatIntro();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return ListView(
      padding: const EdgeInsets.all(AppSpacing.xl),
      children: <Widget>[
        const SizedBox(height: AppSpacing.xl),
        Container(
          width: 64,
          height: 64,
          alignment: Alignment.center,
          decoration: BoxDecoration(
            color: AppColors.brandTint,
            borderRadius: BorderRadius.circular(AppRadius.lg),
          ),
          child: const Icon(Icons.auto_awesome_rounded,
              size: 30, color: AppColors.brand),
        ),
        const SizedBox(height: AppSpacing.md),
        Text('Your AI advisor', textAlign: TextAlign.center, style: text.titleLarge),
        const SizedBox(height: AppSpacing.xs),
        Text(
          'It knows your tasks, focus, spending, debts and the facts you save '
          'to memory. Ask anything — it may ask you back to give sharper advice.',
          textAlign: TextAlign.center,
          style: text.bodyMedium,
        ),
        const SizedBox(height: AppSpacing.lg),
        for (final String s in const <String>[
          'How am I doing financially this month?',
          'What debt should I clear first?',
          'Help me set a realistic savings goal.',
        ])
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: Text('“$s”',
                textAlign: TextAlign.center,
                style: text.bodySmall?.copyWith(color: AppColors.textSecondary)),
          ),
      ],
    );
  }
}

class _NotConfigured extends StatelessWidget {
  const _NotConfigured();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Icon(Icons.key_off_outlined, size: 40, color: AppColors.textTertiary),
            const SizedBox(height: AppSpacing.sm),
            Text('AI not configured', style: text.titleMedium),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Run the app with a Groq API key '
              '(--dart-define=GROQ_API_KEY=…) to chat with your advisor.',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

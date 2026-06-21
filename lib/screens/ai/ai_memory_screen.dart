import 'package:flutter/material.dart';

import '../../models/ai_memory.dart';
import '../../state/ai_memory_store.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_spacing.dart';
import '../../widgets/app_card.dart';
import '../../widgets/select_chip.dart';

/// Manages the durable facts the AI remembers about the user — their wealth,
/// goals and preferences. Everything here is injected into every AI prompt.
class AiMemoryScreen extends StatelessWidget {
  const AiMemoryScreen({super.key});

  static Route<void> route() =>
      MaterialPageRoute<void>(builder: (_) => const AiMemoryScreen());

  /// Opens the editor pre-filled with [initialText] (used by the chat's
  /// "save to memory" action).
  static Future<void> addMemory(BuildContext context, AiMemoryStore store,
          {String? initialText}) =>
      _AiMemoryEditor.show(context, store, initialText: initialText);

  @override
  Widget build(BuildContext context) {
    final AiMemoryStore store = AiMemoryScope.of(context);

    return Scaffold(
      backgroundColor: AppColors.canvas,
      appBar: AppBar(
        title: const Text('AI memory'),
        titleTextStyle: Theme.of(context).textTheme.titleLarge,
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: AppColors.ink,
        foregroundColor: AppColors.onInk,
        onPressed: () => _AiMemoryEditor.show(context, store),
        icon: const Icon(Icons.add_rounded),
        label: const Text('Remember'),
      ),
      body: store.isEmpty
          ? const _EmptyState()
          : ListView(
              padding: const EdgeInsets.fromLTRB(AppSpacing.screenX,
                  AppSpacing.md, AppSpacing.screenX, 96),
              children: <Widget>[
                Text(
                  'These facts are shared with the AI so its coaching, advice '
                  'and reports fit your real situation.',
                  style: Theme.of(context).textTheme.bodySmall,
                ),
                const SizedBox(height: AppSpacing.md),
                for (final AiMemoryKind kind in AiMemoryKind.values)
                  if (store.ofKind(kind).isNotEmpty)
                    _KindGroup(
                        kind: kind, entries: store.ofKind(kind), store: store),
              ],
            ),
    );
  }
}

class _KindGroup extends StatelessWidget {
  const _KindGroup(
      {required this.kind, required this.entries, required this.store});

  final AiMemoryKind kind;
  final List<AiMemoryEntry> entries;
  final AiMemoryStore store;

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: <Widget>[
        Padding(
          padding: const EdgeInsets.only(
              left: 2, top: AppSpacing.sm, bottom: AppSpacing.xs),
          child: Row(
            children: <Widget>[
              Icon(kind.icon, size: 16, color: kind.color),
              const SizedBox(width: AppSpacing.xs),
              Text(kind.plural.toUpperCase(),
                  style: text.labelSmall?.copyWith(letterSpacing: 0.6)),
            ],
          ),
        ),
        for (final AiMemoryEntry e in entries)
          Padding(
            padding: const EdgeInsets.only(bottom: AppSpacing.xs),
            child: AppCard(
              padding: const EdgeInsets.symmetric(
                  horizontal: AppSpacing.md, vertical: AppSpacing.sm),
              onTap: () => _AiMemoryEditor.show(context, store, entry: e),
              child: Row(
                children: <Widget>[
                  Expanded(child: Text(e.content, style: text.bodyMedium)),
                  const SizedBox(width: AppSpacing.sm),
                  InkResponse(
                    onTap: () => _delete(context, e),
                    radius: 22,
                    child: Icon(Icons.close_rounded,
                        size: 18, color: AppColors.textTertiary),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }

  void _delete(BuildContext context, AiMemoryEntry entry) {
    store.remove(entry.id);
  }
}

class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(AppSpacing.xxl),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                color: AppColors.brandTint,
                borderRadius: BorderRadius.circular(AppRadius.lg),
              ),
              child: const Icon(Icons.psychology_outlined,
                  size: 34, color: AppColors.brand),
            ),
            const SizedBox(height: AppSpacing.lg),
            Text('Teach the AI about you', style: text.titleLarge),
            const SizedBox(height: AppSpacing.xs),
            Text(
              'Add your savings, assets, goals and preferences so its advice '
              'fits your real life. Tap “Remember” to start.',
              textAlign: TextAlign.center,
              style: text.bodyMedium,
            ),
          ],
        ),
      ),
    );
  }
}

/// Bottom sheet to add or edit a memory entry.
class _AiMemoryEditor extends StatefulWidget {
  const _AiMemoryEditor({required this.store, this.entry, this.initialText});

  final AiMemoryStore store;
  final AiMemoryEntry? entry;
  final String? initialText;

  static Future<void> show(BuildContext context, AiMemoryStore store,
      {AiMemoryEntry? entry, String? initialText}) {
    return showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) =>
          _AiMemoryEditor(store: store, entry: entry, initialText: initialText),
    );
  }

  @override
  State<_AiMemoryEditor> createState() => _AiMemoryEditorState();
}

class _AiMemoryEditorState extends State<_AiMemoryEditor> {
  late final TextEditingController _controller = TextEditingController(
      text: widget.entry?.content ?? widget.initialText ?? '');
  late AiMemoryKind _kind = widget.entry?.kind ?? AiMemoryKind.wealth;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  void _save() {
    final String content = _controller.text.trim();
    if (content.isEmpty) return;
    final AiMemoryEntry? existing = widget.entry;
    if (existing == null) {
      widget.store.add(AiMemoryEntry(
        id: 'm${DateTime.now().microsecondsSinceEpoch}',
        content: content,
        kind: _kind,
        createdAt: DateTime.now(),
      ));
    } else {
      widget.store.update(existing.copyWith(content: content, kind: _kind));
    }
    Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final TextTheme text = Theme.of(context).textTheme;
    final bool editing = widget.entry != null;
    return Padding(
      padding: EdgeInsets.only(
        left: AppSpacing.screenX,
        right: AppSpacing.screenX,
        top: AppSpacing.lg,
        bottom: MediaQuery.of(context).viewInsets.bottom + AppSpacing.lg,
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: <Widget>[
          Text(editing ? 'Edit memory' : 'New memory', style: text.titleLarge),
          const SizedBox(height: AppSpacing.md),
          TextField(
            controller: _controller,
            autofocus: true,
            minLines: 2,
            maxLines: 4,
            textCapitalization: TextCapitalization.sentences,
            decoration: const InputDecoration(
              hintText:
                  'e.g. I have ₹8,00,000 saved and want a 6-month emergency fund',
            ),
            onSubmitted: (_) => _save(),
          ),
          const SizedBox(height: AppSpacing.md),
          Text('Type', style: text.labelMedium),
          const SizedBox(height: AppSpacing.xs),
          Wrap(
            spacing: AppSpacing.xs,
            runSpacing: AppSpacing.xs,
            children: <Widget>[
              for (final AiMemoryKind k in AiMemoryKind.values)
                SelectChip(
                  label: k.label,
                  icon: k.icon,
                  color: k.color,
                  selected: _kind == k,
                  onTap: () => setState(() => _kind = k),
                ),
            ],
          ),
          const SizedBox(height: AppSpacing.lg),
          SizedBox(
            width: double.infinity,
            child: FilledButton(
              onPressed: _save,
              style: FilledButton.styleFrom(minimumSize: const Size(0, 48)),
              child: Text(editing ? 'Save' : 'Remember this'),
            ),
          ),
        ],
      ),
    );
  }
}

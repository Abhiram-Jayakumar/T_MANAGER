import 'package:flutter_test/flutter_test.dart';
import 'package:t_manager/data/ai_memory_repository.dart';
import 'package:t_manager/models/ai_memory.dart';
import 'package:t_manager/state/ai_memory_store.dart';

AiMemoryEntry _entry(String id, String content, AiMemoryKind kind) =>
    AiMemoryEntry(
      id: id,
      content: content,
      kind: kind,
      createdAt: DateTime(2026, 6, 20),
    );

void main() {
  test('contextString is empty when there is nothing to share', () {
    final AiMemoryStore store = AiMemoryStore(LocalAiMemoryRepository());
    expect(store.contextString, isEmpty);
    expect(store.isEmpty, isTrue);
  });

  test('add/remove/restore keep entries and counts in sync', () {
    final AiMemoryStore store = AiMemoryStore(LocalAiMemoryRepository());
    final AiMemoryEntry e = _entry('1', 'Saved \$8k', AiMemoryKind.wealth);
    store.add(e);
    expect(store.count, 1);
    expect(store.ofKind(AiMemoryKind.wealth), hasLength(1));

    store.remove('1');
    expect(store.isEmpty, isTrue);

    store.restore(e);
    expect(store.count, 1);
  });

  test('contextString groups entries by kind with headers', () {
    final AiMemoryStore store = AiMemoryStore(LocalAiMemoryRepository());
    store.add(_entry('1', 'I have \$8,000 saved', AiMemoryKind.wealth));
    store.add(_entry('2', 'Buy a house in 3 years', AiMemoryKind.goal));

    final String ctx = store.contextString;
    expect(ctx, contains('Wealth & assets:'));
    expect(ctx, contains('- I have \$8,000 saved'));
    expect(ctx, contains('Goals:'));
    expect(ctx, contains('- Buy a house in 3 years'));
  });

  test('byName falls back to note for unknown kinds', () {
    expect(AiMemoryKind.byName('wealth'), AiMemoryKind.wealth);
    expect(AiMemoryKind.byName('bogus'), AiMemoryKind.note);
    expect(AiMemoryKind.byName(null), AiMemoryKind.note);
  });
}

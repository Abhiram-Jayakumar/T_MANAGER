import 'package:flutter/widgets.dart';

import '../data/ai_memory_repository.dart';
import '../models/ai_memory.dart';

/// Holds the user's durable AI memory entries and persists them through an
/// [AiMemoryRepository]. Same optimistic pattern as the other stores.
///
/// Its [contextString] is injected into every AI prompt so coaching, advice,
/// reports and chat are grounded in what the user has told the assistant about
/// their wealth, goals and preferences.
class AiMemoryStore extends ChangeNotifier {
  AiMemoryStore(this._repo);

  final AiMemoryRepository _repo;

  List<AiMemoryEntry> _entries = <AiMemoryEntry>[];
  bool _loading = true;

  bool get isLoading => _loading;

  /// Entries, newest first.
  List<AiMemoryEntry> get entries {
    final List<AiMemoryEntry> sorted = List<AiMemoryEntry>.of(_entries)
      ..sort((AiMemoryEntry a, AiMemoryEntry b) =>
          b.createdAt.compareTo(a.createdAt));
    return List<AiMemoryEntry>.unmodifiable(sorted);
  }

  bool get isEmpty => _entries.isEmpty;
  int get count => _entries.length;

  List<AiMemoryEntry> ofKind(AiMemoryKind kind) =>
      entries.where((AiMemoryEntry e) => e.kind == kind).toList();

  /// Formatted memory block for AI prompts, grouped by kind. Empty string when
  /// there is nothing to share, so prompts can omit the section cleanly.
  String get contextString {
    if (_entries.isEmpty) return '';
    final StringBuffer buf = StringBuffer();
    for (final AiMemoryKind kind in AiMemoryKind.values) {
      final List<AiMemoryEntry> group = ofKind(kind);
      if (group.isEmpty) continue;
      buf.writeln('${kind.plural}:');
      for (final AiMemoryEntry e in group) {
        buf.writeln('- ${e.content}');
      }
    }
    return buf.toString().trim();
  }

  Future<void> load() async {
    _loading = true;
    notifyListeners();
    try {
      _entries = List<AiMemoryEntry>.of(await _repo.load());
    } catch (e) {
      debugPrint('AiMemoryStore.load failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void add(AiMemoryEntry entry) {
    _entries.add(entry);
    notifyListeners();
    _repo.save(entry);
  }

  void update(AiMemoryEntry entry) {
    final int i = _entries.indexWhere((AiMemoryEntry e) => e.id == entry.id);
    if (i == -1) return;
    _entries[i] = entry;
    notifyListeners();
    _repo.save(entry);
  }

  void remove(String id) {
    _entries.removeWhere((AiMemoryEntry e) => e.id == id);
    notifyListeners();
    _repo.delete(id);
  }

  /// Re-inserts a removed entry (used for undo).
  void restore(AiMemoryEntry entry) {
    _entries.add(entry);
    notifyListeners();
    _repo.save(entry);
  }
}

/// Exposes an [AiMemoryStore] to the widget tree.
class AiMemoryScope extends InheritedNotifier<AiMemoryStore> {
  const AiMemoryScope({
    super.key,
    required AiMemoryStore store,
    required super.child,
  }) : super(notifier: store);

  static AiMemoryStore of(BuildContext context) {
    final AiMemoryScope? scope =
        context.dependOnInheritedWidgetOfExactType<AiMemoryScope>();
    assert(scope?.notifier != null, 'No AiMemoryScope found in context');
    return scope!.notifier!;
  }
}

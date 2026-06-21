import '../models/ai_memory.dart';

/// Persists the user's durable AI memory entries.
abstract interface class AiMemoryRepository {
  Future<List<AiMemoryEntry>> load();
  Future<void> save(AiMemoryEntry entry);
  Future<void> delete(String id);
}

/// In-memory repository for local development. The working copy lives in the
/// store; writes are no-ops (nothing to persist in-process). Starts empty so
/// the user fills it in via the memory manager.
class LocalAiMemoryRepository implements AiMemoryRepository {
  @override
  Future<List<AiMemoryEntry>> load() async => <AiMemoryEntry>[];

  @override
  Future<void> save(AiMemoryEntry entry) async {}

  @override
  Future<void> delete(String id) async {}
}

import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/ai_memory.dart';
import 'ai_memory_repository.dart';

/// Cloud Firestore implementation, scoped to a single user.
///
/// Layout: users/{uid}/ai_memory/{entryId}
class FirestoreAiMemoryRepository implements AiMemoryRepository {
  FirestoreAiMemoryRepository({required this.userId, FirebaseFirestore? firestore})
      : _injected = firestore;

  final String userId;
  final FirebaseFirestore? _injected;

  // Resolved lazily so merely constructing the repository never touches
  // FirebaseFirestore.instance (which throws before Firebase.initializeApp).
  FirebaseFirestore get _db => _injected ?? FirebaseFirestore.instance;

  CollectionReference<Map<String, dynamic>> get _col =>
      _db.collection('users').doc(userId).collection('ai_memory');

  @override
  Future<List<AiMemoryEntry>> load() async {
    final QuerySnapshot<Map<String, dynamic>> snap =
        await _col.orderBy('createdAt').get();
    return snap.docs.map((QueryDocumentSnapshot<Map<String, dynamic>> d) {
      final Map<String, dynamic> data = d.data();
      return AiMemoryEntry(
        id: d.id,
        content: (data['content'] as String?) ?? '',
        kind: AiMemoryKind.byName(data['kind'] as String?),
        createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      );
    }).toList();
  }

  @override
  Future<void> save(AiMemoryEntry entry) async {
    await _col.doc(entry.id).set(<String, dynamic>{
      'content': entry.content,
      'kind': entry.kind.name,
      'createdAt': Timestamp.fromDate(entry.createdAt),
      'updatedAt': FieldValue.serverTimestamp(),
    });
  }

  @override
  Future<void> delete(String id) => _col.doc(id).delete();
}

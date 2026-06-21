import 'package:cloud_firestore/cloud_firestore.dart';

import '../models/user_prefs.dart';
import 'prefs_repository.dart';

/// Stores preferences AND the user profile on the `users/{uid}` document, so
/// every user has a real record in Firestore (email, display name, timestamps)
/// alongside their settings.
class FirestorePrefsRepository implements PrefsRepository {
  FirestorePrefsRepository({
    required this.userId,
    required this.email,
    this.displayName,
    FirebaseFirestore? firestore,
  }) : _injected = firestore;

  final String userId;
  final String email;
  final String? displayName;
  final FirebaseFirestore? _injected;

  FirebaseFirestore get _db => _injected ?? FirebaseFirestore.instance;

  DocumentReference<Map<String, dynamic>> get _doc =>
      _db.collection('users').doc(userId);

  @override
  Future<UserPrefs> load() async {
    final DocumentSnapshot<Map<String, dynamic>> snap = await _doc.get();
    final Map<String, dynamic> data = snap.data() ?? <String, dynamic>{};

    // Ensure a profile record exists / stays current.
    await _doc.set(<String, dynamic>{
      'email': email,
      if (displayName != null) 'displayName': displayName,
      'updatedAt': FieldValue.serverTimestamp(),
      if (!snap.exists) 'createdAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));

    return UserPrefs(
      focusMinutes: (data['focusMinutes'] as num?)?.toInt() ?? 25,
      blockedApps: (data['blockedApps'] as List<dynamic>?)
              ?.map((dynamic e) => e.toString())
              .toSet() ??
          const <String>{'instagram', 'youtube', 'tiktok'},
      themeMode: UserPrefs.themeModeFromName(data['themeMode'] as String?),
    );
  }

  @override
  Future<void> save(UserPrefs prefs) async {
    await _doc.set(<String, dynamic>{
      'focusMinutes': prefs.focusMinutes,
      'blockedApps': prefs.blockedApps.toList(),
      'themeMode': UserPrefs.themeModeToName(prefs.themeMode),
      'updatedAt': FieldValue.serverTimestamp(),
    }, SetOptions(merge: true));
  }
}

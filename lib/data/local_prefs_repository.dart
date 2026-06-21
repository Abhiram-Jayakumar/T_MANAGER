import '../models/user_prefs.dart';
import 'prefs_repository.dart';

/// In-memory preferences for local dev mode (no persistence across launches).
class LocalPrefsRepository implements PrefsRepository {
  UserPrefs _prefs = const UserPrefs();

  @override
  Future<UserPrefs> load() async => _prefs;

  @override
  Future<void> save(UserPrefs prefs) async => _prefs = prefs;
}

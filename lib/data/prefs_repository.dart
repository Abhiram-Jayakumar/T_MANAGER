import '../models/user_prefs.dart';

/// Loads and saves per-user preferences (and ensures a user profile record).
abstract interface class PrefsRepository {
  Future<UserPrefs> load();
  Future<void> save(UserPrefs prefs);
}

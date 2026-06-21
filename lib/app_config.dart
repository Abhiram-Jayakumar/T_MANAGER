/// Selects which backend the app runs against.
enum AppBackend {
  /// In-memory / mock — runs with zero external setup (default for development).
  local,

  /// Firebase Auth + Cloud Firestore. Requires a configured Firebase project
  /// (`flutterfire configure`) before this can be selected. See FIREBASE_SETUP.md.
  firebase,
}

/// Global app configuration.
///
/// Flip [backend] to [AppBackend.firebase] once `flutterfire configure` has
/// generated `lib/firebase_options.dart`. No UI code needs to change — the auth
/// and repository layers swap implementations based on this flag.
abstract final class AppConfig {
  AppConfig._();

  static const AppBackend backend = AppBackend.firebase;

  static bool get useFirebase => backend == AppBackend.firebase;
}

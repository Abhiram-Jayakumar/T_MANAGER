import '../models/app_user.dart';

/// Thrown on authentication failures with a user-facing [message].
class AuthException implements Exception {
  const AuthException(this.message);
  final String message;

  @override
  String toString() => 'AuthException: $message';
}

/// Provider-agnostic authentication contract. The UI depends only on this.
abstract interface class AuthService {
  /// Emits the current user (or null when signed out) and on every change.
  Stream<AppUser?> authStateChanges();

  /// The currently signed-in user, if any.
  AppUser? get currentUser;

  Future<AppUser> signIn({required String email, required String password});

  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  });

  Future<void> signOut();
}

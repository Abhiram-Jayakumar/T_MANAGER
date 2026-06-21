import 'dart:async';

import '../models/app_user.dart';
import 'auth_service.dart';

/// In-memory auth for local development — no Firebase required.
///
/// Accepts any well-formed email with a password of 6+ characters. State is not
/// persisted, so each app launch starts signed out (which lets you exercise the
/// real auth UI). Swap for [FirebaseAuthService] via [AppConfig].
class MockAuthService implements AuthService {
  final StreamController<AppUser?> _controller =
      StreamController<AppUser?>.broadcast();

  AppUser? _user;

  @override
  AppUser? get currentUser => _user;

  @override
  Stream<AppUser?> authStateChanges() async* {
    yield _user;
    yield* _controller.stream;
  }

  @override
  Future<AppUser> signIn({
    required String email,
    required String password,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _validate(email, password);
    return _emit(AppUser(id: 'mock-${email.hashCode}', email: email.trim()));
  }

  @override
  Future<AppUser> signUp({
    required String email,
    required String password,
    required String name,
  }) async {
    await Future<void>.delayed(const Duration(milliseconds: 400));
    _validate(email, password);
    return _emit(AppUser(
      id: 'mock-${email.hashCode}',
      email: email.trim(),
      displayName: name.trim().isEmpty ? null : name.trim(),
    ));
  }

  @override
  Future<void> signOut() async {
    _user = null;
    _controller.add(null);
  }

  AppUser _emit(AppUser user) {
    _user = user;
    _controller.add(user);
    return user;
  }

  void _validate(String email, String password) {
    final bool emailOk =
        RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$').hasMatch(email.trim());
    if (!emailOk) throw const AuthException('Enter a valid email address.');
    if (password.length < 6) {
      throw const AuthException('Password must be at least 6 characters.');
    }
  }
}

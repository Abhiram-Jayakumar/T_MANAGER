import 'package:flutter/widgets.dart';

import '../services/auth_service.dart';

/// Exposes the app's [AuthService] to the widget tree (e.g. for sign-out).
/// The service instance is stable, so this never triggers rebuilds.
class AuthScope extends InheritedWidget {
  const AuthScope({
    super.key,
    required this.service,
    required super.child,
  });

  final AuthService service;

  static AuthService of(BuildContext context) {
    final AuthScope? scope =
        context.dependOnInheritedWidgetOfExactType<AuthScope>();
    assert(scope != null, 'No AuthScope found in context');
    return scope!.service;
  }

  @override
  bool updateShouldNotify(AuthScope oldWidget) => service != oldWidget.service;
}

import 'package:flutter/material.dart';

/// App-level holder of the active [ThemeMode]. Lives above `MaterialApp` so the
/// whole app (including the sign-in screen) reacts to changes. The per-user
/// preference is loaded from Firestore into here after sign-in.
class ThemeController extends ChangeNotifier {
  ThemeMode _mode = ThemeMode.system;

  ThemeMode get mode => _mode;

  void setMode(ThemeMode mode) {
    if (mode == _mode) return;
    _mode = mode;
    notifyListeners();
  }
}

/// Exposes the [ThemeController] to the widget tree.
class ThemeScope extends InheritedNotifier<ThemeController> {
  const ThemeScope({
    super.key,
    required ThemeController controller,
    required super.child,
  }) : super(notifier: controller);

  static ThemeController of(BuildContext context) {
    final ThemeScope? scope =
        context.dependOnInheritedWidgetOfExactType<ThemeScope>();
    assert(scope?.notifier != null, 'No ThemeScope found in context');
    return scope!.notifier!;
  }
}

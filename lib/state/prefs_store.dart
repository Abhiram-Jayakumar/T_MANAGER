import 'package:flutter/material.dart';

import '../data/prefs_repository.dart';
import '../models/user_prefs.dart';

/// Holds per-user [UserPrefs] and persists every change to the repository
/// (Firestore in firebase mode). Optimistic: UI updates immediately.
class PrefsStore extends ChangeNotifier {
  PrefsStore(this._repo);

  final PrefsRepository _repo;

  UserPrefs _prefs = const UserPrefs();
  bool _loading = true;

  bool get isLoading => _loading;
  UserPrefs get prefs => _prefs;
  int get focusMinutes => _prefs.focusMinutes;
  Set<String> get blockedApps => _prefs.blockedApps;
  ThemeMode get themeMode => _prefs.themeMode;

  Future<void> load() async {
    try {
      _prefs = await _repo.load();
    } catch (e) {
      debugPrint('PrefsStore.load failed: $e');
    } finally {
      _loading = false;
      notifyListeners();
    }
  }

  void setFocusMinutes(int minutes) {
    if (minutes == _prefs.focusMinutes) return;
    _prefs = _prefs.copyWith(focusMinutes: minutes);
    notifyListeners();
    _repo.save(_prefs);
  }

  void toggleBlockedApp(String id) {
    final Set<String> next = Set<String>.of(_prefs.blockedApps);
    if (!next.remove(id)) next.add(id);
    _prefs = _prefs.copyWith(blockedApps: next);
    notifyListeners();
    _repo.save(_prefs);
  }

  void setThemeMode(ThemeMode mode) {
    if (mode == _prefs.themeMode) return;
    _prefs = _prefs.copyWith(themeMode: mode);
    notifyListeners();
    _repo.save(_prefs);
  }
}

/// Exposes a [PrefsStore] to the widget tree.
class PrefsScope extends InheritedNotifier<PrefsStore> {
  const PrefsScope({
    super.key,
    required PrefsStore store,
    required super.child,
  }) : super(notifier: store);

  static PrefsStore of(BuildContext context) {
    final PrefsScope? scope =
        context.dependOnInheritedWidgetOfExactType<PrefsScope>();
    assert(scope?.notifier != null, 'No PrefsScope found in context');
    return scope!.notifier!;
  }
}

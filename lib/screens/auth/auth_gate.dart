import 'dart:async';

import 'package:flutter/material.dart';

import '../../app_config.dart';
import '../../data/ai_memory_repository.dart';
import '../../data/finance_repository.dart';
import '../../data/firestore_ai_memory_repository.dart';
import '../../data/firestore_finance_repository.dart';
import '../../data/firestore_prefs_repository.dart';
import '../../data/firestore_task_repository.dart';
import '../../data/local_finance_repository.dart';
import '../../data/local_prefs_repository.dart';
import '../../data/local_task_repository.dart';
import '../../data/prefs_repository.dart';
import '../../data/task_repository.dart';
import '../../models/app_user.dart';
import '../../services/ai_service.dart';
import '../../services/alarm_router.dart';
import '../../services/auth_service.dart';
import '../../services/notification_service.dart';
import '../../state/ai_controller.dart';
import '../../state/ai_memory_store.dart';
import '../../state/alarm_watcher.dart';
import '../../state/finance_store.dart';
import '../../state/focus_controller.dart';
import '../../state/prefs_store.dart';
import '../../state/task_store.dart';
import '../../state/theme_controller.dart';
import '../../state/timer_controller.dart';
import '../../theme/app_colors.dart';
import '../../theme/app_theme.dart';
import '../app_shell.dart';
import 'auth_screen.dart';

/// Decides what to show based on auth state:
/// loading splash → [AuthScreen] (signed out) → [AppShell] (signed in).
///
/// Owns the per-user [TaskStore]: it is created (and the right repository
/// chosen) when a user signs in, and disposed on sign-out / user change.
class AuthGate extends StatefulWidget {
  const AuthGate({
    super.key,
    required this.auth,
    required this.themeController,
    this.notifications = const NoopNotificationService(),
    this.ai = const NoopAiService(),
  });

  final AuthService auth;
  final ThemeController themeController;
  final NotificationService notifications;
  final AiService ai;

  @override
  State<AuthGate> createState() => _AuthGateState();
}

class _AuthGateState extends State<AuthGate> {
  StreamSubscription<AppUser?>? _sub;
  AppUser? _user;
  bool _resolved = false;
  TaskStore? _store;
  TimerController? _timer;
  FocusController? _focus;
  FinanceStore? _finance;
  PrefsStore? _prefs;
  AiController? _aiController;
  AiMemoryStore? _memory;
  AlarmWatcher? _alarmWatcher;

  @override
  void initState() {
    super.initState();
    _sub = widget.auth.authStateChanges().listen(_onUserChanged);
  }

  void _onUserChanged(AppUser? user) {
    final bool sameUser = user?.id == _user?.id;
    if (user == null) {
      _disposeSession();
      widget.notifications.cancelAll();
      widget.themeController.setMode(ThemeMode.system);
    } else if (!sameUser) {
      _disposeSession();
      final TaskStore store = TaskStore(
        _repositoryFor(user),
        notifications: widget.notifications,
      )..load();
      _store = store;
      // Foreground alarm: show the full-screen alarm the moment a due time hits.
      _alarmWatcher = AlarmWatcher(store, routeToAlarm);
      _timer = TimerController(store);
      _focus = FocusController(store);
      _finance = FinanceStore(
        _financeRepositoryFor(user),
        notifications: widget.notifications,
      )..load();
      final PrefsStore prefs = PrefsStore(_prefsRepositoryFor(user));
      _prefs = prefs;
      prefs.addListener(_syncTheme); // push saved theme once loaded / on change
      prefs.load();
      _aiController = AiController(widget.ai);
      _memory = AiMemoryStore(_memoryRepositoryFor(user))..load();
    }
    if (!mounted) return;
    setState(() {
      _user = user;
      _resolved = true;
    });
  }

  void _syncTheme() {
    final PrefsStore? prefs = _prefs;
    if (prefs != null) widget.themeController.setMode(prefs.themeMode);
  }

  void _disposeSession() {
    _alarmWatcher?.dispose();
    _alarmWatcher = null;
    _timer?.dispose();
    _timer = null;
    _focus?.dispose();
    _focus = null;
    _store?.dispose();
    _store = null;
    _finance?.dispose();
    _finance = null;
    _prefs?.removeListener(_syncTheme);
    _prefs?.dispose();
    _prefs = null;
    _aiController?.dispose();
    _aiController = null;
    _memory?.dispose();
    _memory = null;
  }

  TaskRepository _repositoryFor(AppUser user) {
    return AppConfig.useFirebase
        ? FirestoreTaskRepository(userId: user.id)
        : LocalTaskRepository();
  }

  FinanceRepository _financeRepositoryFor(AppUser user) {
    return AppConfig.useFirebase
        ? FirestoreFinanceRepository(userId: user.id)
        : LocalFinanceRepository();
  }

  PrefsRepository _prefsRepositoryFor(AppUser user) {
    return AppConfig.useFirebase
        ? FirestorePrefsRepository(
            userId: user.id,
            email: user.email,
            displayName: user.displayName,
          )
        : LocalPrefsRepository();
  }

  AiMemoryRepository _memoryRepositoryFor(AppUser user) {
    return AppConfig.useFirebase
        ? FirestoreAiMemoryRepository(userId: user.id)
        : LocalAiMemoryRepository();
  }

  @override
  void dispose() {
    _sub?.cancel();
    _disposeSession();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final bool signedIn = _user != null &&
        _store != null &&
        _timer != null &&
        _focus != null &&
        _finance != null &&
        _prefs != null &&
        _aiController != null &&
        _memory != null;

    final Widget home = !_resolved
        ? const _Splash()
        : signedIn
            ? const AppShell()
            : AuthScreen(auth: widget.auth);

    return ListenableBuilder(
      listenable: widget.themeController,
      builder: (BuildContext context, _) {
        return MaterialApp(
          title: 'T-Manager',
          // A stable key so background-triggered alarms can push routes. Kept on
          // a MaterialApp that never moves in the tree — the per-session scopes
          // are injected via [builder] (below) rather than wrapped above it, so
          // flipping signed-in state doesn't re-parent the Navigator.
          navigatorKey: appNavigatorKey,
          debugShowCheckedModeBanner: false,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: widget.themeController.mode,
          // Keep AppColors' brightness in sync with the resolved theme, and
          // provide the per-session scopes ABOVE the Navigator so routes pushed
          // from any tab (e.g. the More tab, or the alarm screen) inherit them.
          builder: (BuildContext context, Widget? child) {
            AppColors.brightness = Theme.of(context).brightness;
            return _withScopes(child!);
          },
          home: home,
        );
      },
    );
  }

  /// Wraps [child] (the app Navigator) in the per-session scopes when signed in.
  Widget _withScopes(Widget child) {
    if (_store == null ||
        _timer == null ||
        _focus == null ||
        _finance == null ||
        _prefs == null ||
        _aiController == null ||
        _memory == null) {
      return child;
    }
    return TaskScope(
      store: _store!,
      child: TimerScope(
        controller: _timer!,
        child: FocusModeScope(
          controller: _focus!,
          child: FinanceScope(
            store: _finance!,
            child: PrefsScope(
              store: _prefs!,
              child: AiScope(
                controller: _aiController!,
                child: AiMemoryScope(
                  store: _memory!,
                  child: child,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.canvas,
      body: const Center(
        child: CircularProgressIndicator(color: AppColors.brand),
      ),
    );
  }
}

import 'dart:convert';

import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app_config.dart';
import 'firebase_options.dart';
import 'screens/auth/auth_gate.dart';
import 'services/ai_service.dart';
import 'services/auth_service.dart';
import 'services/firebase_auth_service.dart';
import 'services/groq_ai_service.dart';
import 'services/local_notification_service.dart';
import 'services/mock_auth_service.dart';
import 'services/notification_service.dart';
import 'state/auth_scope.dart';
import 'state/theme_controller.dart';

/// Groq API key from a compile-time define (free, no billing):
///   flutter run --dart-define=GROQ_API_KEY=gsk_...
/// or, via the "T-Manager (Groq)" launch config,
///   --dart-define-from-file=env.json
const String _groqApiKeyDefine = String.fromEnvironment('GROQ_API_KEY');

/// Resolves the Groq key. Prefers the compile-time define; if that's empty
/// (e.g. launched without the dart-define), falls back to the `env.json` that
/// ships as a bundled asset — so the key works no matter how the app is run.
Future<String> _resolveGroqKey() async {
  if (_groqApiKeyDefine.isNotEmpty) return _groqApiKeyDefine;
  try {
    final String raw = await rootBundle.loadString('env.json');
    final Object? decoded = jsonDecode(raw);
    if (decoded is Map<String, dynamic>) {
      final Object? key = decoded['GROQ_API_KEY'];
      if (key is String && key.isNotEmpty && key != 'gsk_your_key_here') {
        return key;
      }
    }
  } catch (e) {
    debugPrint('Groq key: no bundled env.json ($e)');
  }
  return '';
}

AiService _resolveAiService(String key) {
  if (key.isNotEmpty) return GroqAiService(apiKey: key);
  return const NoopAiService();
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  if (AppConfig.useFirebase) {
    await Firebase.initializeApp(
      options: DefaultFirebaseOptions.currentPlatform,
    );
    // Offline persistence (enabled by default on mobile; explicit for clarity).
    FirebaseFirestore.instance.settings =
        const Settings(persistenceEnabled: true);
  }

  final AuthService auth =
      AppConfig.useFirebase ? FirebaseAuthService() : MockAuthService();

  // AI is optional — enabled when a Groq key is found (dart-define or env.json).
  final AiService ai = _resolveAiService(await _resolveGroqKey());

  // On-device reminders work on mobile; fall back to a no-op elsewhere (web).
  final NotificationService notifications =
      kIsWeb ? const NoopNotificationService() : LocalNotificationService();
  await notifications.init();
  await notifications.requestPermission();

  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.dark,
      statusBarBrightness: Brightness.light,
    ),
  );
  runApp(TManagerApp(auth: auth, notifications: notifications, ai: ai));
}

class TManagerApp extends StatefulWidget {
  const TManagerApp({
    super.key,
    required this.auth,
    this.notifications = const NoopNotificationService(),
    this.ai = const NoopAiService(),
  });

  final AuthService auth;
  final NotificationService notifications;
  final AiService ai;

  @override
  State<TManagerApp> createState() => _TManagerAppState();
}

class _TManagerAppState extends State<TManagerApp> {
  final ThemeController _theme = ThemeController();

  @override
  void dispose() {
    _theme.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    // AuthGate owns the MaterialApp so the per-session scopes it provides sit
    // above the Navigator and are inherited by every pushed route.
    return ThemeScope(
      controller: _theme,
      child: AuthScope(
        service: widget.auth,
        child: AuthGate(
          auth: widget.auth,
          notifications: widget.notifications,
          ai: widget.ai,
          themeController: _theme,
        ),
      ),
    );
  }
}

import 'dart:io';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Bridge to the native Android app-blocking enforcement.
///
/// Enforcement lives in Kotlin: a `FocusAccessibilityService` detects when a
/// blocked app opens and bounces the user out (optionally behind a focus
/// overlay). This class is a thin method-channel wrapper; on non-Android
/// platforms — or if the native side isn't present yet (e.g. the app was hot
/// reloaded without a full reinstall) — every method degrades to a safe no-op.
abstract final class AppBlocker {
  AppBlocker._();

  static const MethodChannel _channel =
      MethodChannel('com.tmanager.t_manager/app_blocker');

  static bool get _supported => Platform.isAndroid;

  /// Invokes a channel method, swallowing the case where the native handler is
  /// missing (returns [fallback] instead of throwing).
  static Future<T?> _invoke<T>(String method,
      [Map<String, dynamic>? args, T? fallback]) async {
    if (!_supported) return fallback;
    try {
      return await _channel.invokeMethod<T>(method, args);
    } on MissingPluginException {
      debugPrint('AppBlocker: native handler missing for "$method" '
          '(full reinstall needed after native changes).');
      return fallback;
    } on PlatformException catch (e) {
      debugPrint('AppBlocker: "$method" failed: ${e.message}');
      return fallback;
    }
  }

  /// Whether our accessibility service is enabled — the one permission that is
  /// strictly required for blocking to work.
  static Future<bool> hasAccessibility() async =>
      await _invoke<bool>('isAccessibilityEnabled', null, false) ?? false;

  /// Opens the system Accessibility settings so the user can enable the service.
  static Future<void> openAccessibilitySettings() =>
      _invoke<void>('openAccessibilitySettings');

  /// Whether "Display over other apps" is granted. Optional — it only adds the
  /// polished "stay focused" cover screen; blocking works without it.
  static Future<bool> hasOverlayPermission() async =>
      await _invoke<bool>('hasOverlayPermission', null, false) ?? false;

  /// Opens the system "Display over other apps" settings page.
  static Future<void> openOverlaySettings() =>
      _invoke<void>('openOverlaySettings');

  /// True when blocking can actually be enforced (accessibility enabled).
  static Future<bool> canEnforce() => hasAccessibility();

  /// Starts blocking the given app [packages] until [endTime].
  static Future<void> start(List<String> packages, DateTime endTime) async {
    if (packages.isEmpty) return;
    await _invoke<void>('startBlocking', <String, dynamic>{
      'packages': packages,
      'endTime': endTime.millisecondsSinceEpoch,
    });
  }

  /// Stops blocking for the current session.
  static Future<void> stop() => _invoke<void>('stopBlocking');
}

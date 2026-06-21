import 'package:flutter/material.dart';

/// Per-user preferences persisted to Firestore (the `users/{uid}` document).
class UserPrefs {
  const UserPrefs({
    this.focusMinutes = 25,
    this.blockedApps = const <String>{'instagram', 'youtube', 'tiktok'},
    this.themeMode = ThemeMode.system,
  });

  /// Default focus-session length, in minutes.
  final int focusMinutes;

  /// Ids (from [BlockableApp]) the user wants blocked during focus.
  final Set<String> blockedApps;

  /// Light / dark / follow-system appearance.
  final ThemeMode themeMode;

  UserPrefs copyWith({
    int? focusMinutes,
    Set<String>? blockedApps,
    ThemeMode? themeMode,
  }) {
    return UserPrefs(
      focusMinutes: focusMinutes ?? this.focusMinutes,
      blockedApps: blockedApps ?? this.blockedApps,
      themeMode: themeMode ?? this.themeMode,
    );
  }

  /// Serialize the theme mode to a stable string.
  static String themeModeToName(ThemeMode m) => m.name; // system|light|dark

  static ThemeMode themeModeFromName(String? s) =>
      ThemeMode.values.asNameMap()[s] ?? ThemeMode.system;
}

import 'package:flutter/material.dart';

/// Central color tokens for T-Manager, now brightness-aware.
///
/// Theme-varying tokens are getters that switch on [brightness] (set once per
/// frame from the active theme — see `main.dart`). Saturated brand/functional
/// hues stay `const` because they read well on both light and dark surfaces.
/// `*Static` tokens never flip — they back the always-dark accent cards
/// (AI coach, focus session, level card, timer bar).
abstract final class AppColors {
  AppColors._();

  /// Current UI brightness. Updated by the app shell each build.
  static Brightness brightness = Brightness.light;
  static bool get _d => brightness == Brightness.dark;

  // ---- Brand / accent (constant across themes) ------------------------------
  static const Color brand = Color(0xFF7C5CFC);
  static const Color brandDark = Color(0xFF5B3FD6);
  static Color get brandTint => _d ? const Color(0xFF2A2440) : const Color(0xFFEDE8FF);

  /// Gradient behind the home header (top → bottom).
  static List<Color> get headerGradient => _d
      ? const <Color>[Color(0xFF2A2440), Color(0xFF1C1928), Color(0xFF131017)]
      : const <Color>[Color(0xFFCBB8FF), Color(0xFFE7DEFF), Color(0xFFF5F3EE)];

  // ---- Neutrals (flip with theme) -------------------------------------------
  static Color get canvas => _d ? const Color(0xFF131017) : const Color(0xFFF5F3EE);
  static Color get surface => _d ? const Color(0xFF1D1A23) : const Color(0xFFFFFFFF);
  static Color get surfaceMuted =>
      _d ? const Color(0xFF2A2632) : const Color(0xFFEFEDE7);

  /// High-emphasis / primary-CTA color (dark in light mode, light in dark mode).
  static Color get ink => _d ? const Color(0xFFF3F1EC) : const Color(0xFF15131C);
  static Color get inkSoft => _d ? const Color(0xFFC9C5D2) : const Color(0xFF3A3744);

  /// Foreground used on top of [ink].
  static Color get onInk => _d ? const Color(0xFF15131C) : const Color(0xFFFDFDFB);

  static Color get textPrimary =>
      _d ? const Color(0xFFF1EFF5) : const Color(0xFF15131C);
  static Color get textSecondary =>
      _d ? const Color(0xFFA8A4B4) : const Color(0xFF6B6776);
  static Color get textTertiary =>
      _d ? const Color(0xFF6E6A7A) : const Color(0xFFA29EAD);

  static Color get border => _d ? const Color(0xFF2F2B38) : const Color(0xFFE7E4DD);
  static Color get borderStrong =>
      _d ? const Color(0xFF3C3848) : const Color(0xFFD9D5CD);

  // ---- Always-dark accent surfaces (never flip) -----------------------------
  static const Color inkStatic = Color(0xFF15131C);
  static const Color onInkStatic = Color(0xFFFDFDFB);

  // ---- Functional (saturated hue const; tint flips) -------------------------
  static const Color success = Color(0xFF1FA971);
  static Color get successTint =>
      _d ? const Color(0xFF13301F) : const Color(0xFFE3F5EC);
  static const Color warning = Color(0xFFE0921A);
  static Color get warningTint =>
      _d ? const Color(0xFF3A2C12) : const Color(0xFFFBF0DC);
  static const Color danger = Color(0xFFE5484D);
  static Color get dangerTint =>
      _d ? const Color(0xFF3A1E20) : const Color(0xFFFBE6E7);
  static const Color info = Color(0xFF2F7DF6);
  static Color get infoTint =>
      _d ? const Color(0xFF15263F) : const Color(0xFFE4EEFD);

  /// Notification badge.
  static const Color badge = Color(0xFFE5484D);
}

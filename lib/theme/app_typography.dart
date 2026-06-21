import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Type scale built on Plus Jakarta Sans — a friendly, geometric sans that
/// reads well at both display and label sizes.
///
/// Roles loosely follow Material's type system (display / headline / title /
/// body / label) so widgets can pull semantic styles from the theme.
abstract final class AppTypography {
  AppTypography._();

  static TextTheme textTheme([Brightness brightness = Brightness.light]) {
    final bool dark = brightness == Brightness.dark;
    final Color primary = dark ? const Color(0xFFF1EFF5) : const Color(0xFF15131C);
    final Color secondary = dark ? const Color(0xFFA8A4B4) : const Color(0xFF6B6776);
    final Color tertiary = dark ? const Color(0xFF6E6A7A) : const Color(0xFFA29EAD);

    final TextTheme base = dark
        ? GoogleFonts.plusJakartaSansTextTheme(ThemeData.dark().textTheme)
        : GoogleFonts.plusJakartaSansTextTheme();

    TextStyle s(
      double size,
      FontWeight weight, {
      double? height,
      double letterSpacing = -0.2,
      Color? color,
    }) {
      return GoogleFonts.plusJakartaSans(
        fontSize: size,
        fontWeight: weight,
        height: height,
        letterSpacing: letterSpacing,
        color: color ?? primary,
      );
    }

    return base.copyWith(
      // Display — big greeting / hero numbers.
      displaySmall: s(34, FontWeight.w800, height: 1.1, letterSpacing: -0.8),
      headlineLarge: s(28, FontWeight.w800, height: 1.15, letterSpacing: -0.6),
      headlineMedium: s(24, FontWeight.w700, height: 1.2, letterSpacing: -0.4),

      // Titles — card headers, section labels.
      titleLarge: s(20, FontWeight.w700, height: 1.25),
      titleMedium: s(17, FontWeight.w600, height: 1.3),
      titleSmall: s(15, FontWeight.w600, height: 1.3),

      // Body.
      bodyLarge: s(16, FontWeight.w500, height: 1.5, color: secondary),
      bodyMedium: s(14, FontWeight.w500, height: 1.5, color: secondary),
      bodySmall: s(13, FontWeight.w500, height: 1.45, color: tertiary),

      // Labels — buttons, chips, nav.
      labelLarge: s(15, FontWeight.w700, letterSpacing: -0.1),
      labelMedium: s(13, FontWeight.w600, letterSpacing: 0),
      labelSmall: s(11, FontWeight.w600, letterSpacing: 0.1, color: tertiary),
    );
  }
}

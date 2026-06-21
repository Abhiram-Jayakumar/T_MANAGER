import 'package:flutter/material.dart';

/// A small, consistent elevation scale. Soft, low-contrast shadows keep the
/// card-based layout calm rather than heavy.
abstract final class AppShadows {
  AppShadows._();

  /// Resting elevation for cards.
  static const List<BoxShadow> card = <BoxShadow>[
    BoxShadow(
      color: Color(0x0F1A1626),
      blurRadius: 24,
      offset: Offset(0, 8),
    ),
    BoxShadow(
      color: Color(0x0A1A1626),
      blurRadius: 2,
      offset: Offset(0, 1),
    ),
  ];

  /// Floating elements (bottom nav, FAB-like CTAs).
  static const List<BoxShadow> floating = <BoxShadow>[
    BoxShadow(
      color: Color(0x141A1626),
      blurRadius: 28,
      offset: Offset(0, 12),
    ),
  ];
}

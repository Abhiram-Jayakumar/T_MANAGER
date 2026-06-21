import 'package:flutter/material.dart';

/// Canonical, ordered list of icons available for custom categories.
///
/// Persisting the *index* into this list (rather than a raw code point) keeps
/// every [IconData] const, so Flutter's icon tree-shaking still works.
abstract final class CategoryIcons {
  CategoryIcons._();

  static const List<IconData> options = <IconData>[
    Icons.label_outline_rounded,
    Icons.flag_outlined,
    Icons.home_outlined,
    Icons.shopping_bag_outlined,
    Icons.fitness_center_rounded,
    Icons.code_rounded,
    Icons.flight_takeoff_rounded,
    Icons.restaurant_rounded,
  ];

  static const IconData fallback = Icons.label_outline_rounded;

  /// Index of [icon] in [options], or 0 if not found.
  static int indexOf(IconData icon) {
    final int i = options.indexWhere((IconData o) => o.codePoint == icon.codePoint);
    return i == -1 ? 0 : i;
  }

  /// Resolves a stored index back to a const [IconData].
  static IconData fromIndex(int index) =>
      (index >= 0 && index < options.length) ? options[index] : fallback;
}

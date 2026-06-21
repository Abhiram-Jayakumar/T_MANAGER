import 'package:flutter/material.dart';

/// A single earnable badge.
class AchievementBadge {
  const AchievementBadge({
    required this.id,
    required this.label,
    required this.icon,
    required this.hint,
    required this.earned,
  });

  final String id;
  final String label;
  final IconData icon;
  final String hint;
  final bool earned;
}

/// Progression tiers, ordered by the points required to reach them.
enum AchievementLevel {
  beginner('Beginner', 0),
  consistent('Consistent Performer', 150),
  master('Productivity Master', 400),
  strategist('Financial Strategist', 800),
  elite('Elite Achiever', 1500);

  const AchievementLevel(this.label, this.threshold);

  final String label;
  final int threshold;

  /// The next tier up, or null if already at the top.
  AchievementLevel? get next {
    final int i = index;
    return i + 1 < values.length ? values[i + 1] : null;
  }

  static AchievementLevel forPoints(int points) {
    AchievementLevel level = AchievementLevel.beginner;
    for (final AchievementLevel l in values) {
      if (points >= l.threshold) level = l;
    }
    return level;
  }
}

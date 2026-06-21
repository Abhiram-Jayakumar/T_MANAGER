import 'package:flutter/material.dart';

import '../theme/app_colors.dart';

/// What kind of fact a memory entry records. Drives grouping + the glyph shown
/// in the memory manager, and how it is labelled in the AI prompt context.
enum AiMemoryKind {
  goal('Goal', 'Goals', Icons.flag_rounded, AppColors.brand),
  wealth('Wealth', 'Wealth & assets', Icons.account_balance_wallet_rounded,
      AppColors.success),
  preference('Preference', 'Preferences', Icons.tune_rounded, AppColors.info),
  note('Note', 'Notes', Icons.sticky_note_2_outlined, AppColors.warning);

  const AiMemoryKind(this.label, this.plural, this.icon, this.color);

  final String label;
  final String plural;
  final IconData icon;
  final Color color;

  static AiMemoryKind byName(String? name) => values.firstWhere(
        (AiMemoryKind k) => k.name == name,
        orElse: () => AiMemoryKind.note,
      );
}

/// A single durable fact the user wants the AI to remember about them — their
/// wealth, goals, preferences or context. Fed into every AI prompt so advice
/// and reports are personalized.
@immutable
class AiMemoryEntry {
  const AiMemoryEntry({
    required this.id,
    required this.content,
    required this.kind,
    required this.createdAt,
  });

  final String id;
  final String content;
  final AiMemoryKind kind;
  final DateTime createdAt;

  AiMemoryEntry copyWith({
    String? content,
    AiMemoryKind? kind,
  }) {
    return AiMemoryEntry(
      id: id,
      content: content ?? this.content,
      kind: kind ?? this.kind,
      createdAt: createdAt,
    );
  }
}

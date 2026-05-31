import 'package:flutter/material.dart';

/// 倒数本事件分类（系统三类 + 用户自定义）
///
/// [iconName] is the primary visual identifier: a semantic icon name
/// (e.g. 'cake', 'work', 'home').  Falls back to [emoji] for legacy
/// persisted data from custom categories.
class EventCategoryDef {
  const EventCategoryDef({
    required this.id,
    required this.name,
    required this.iconName,
    required this.colorHex,
    required this.isSystem,
    this.emoji,
  });

  final String id;
  final String name;

  /// Semantic icon name used for [categoryIconDataFor].
  final String iconName;

  final String colorHex;
  final bool isSystem;

  /// Legacy emoji identifier — kept only for backward compatibility with
  /// persisted custom categories that stored raw emoji characters.
  final String? emoji;

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'iconName': iconName,
    'colorHex': colorHex,
    'isSystem': isSystem,
    if (emoji != null) 'emoji': emoji,
  };

  factory EventCategoryDef.fromJson(Map<String, dynamic> m) {
    return EventCategoryDef(
      id: m['id'] as String,
      name: m['name'] as String,
      iconName:
          (m['iconName'] as String?) ?? _emojiToIconName(m['emoji'] as String?),
      colorHex: m['colorHex'] as String? ?? '#6366f1',
      isSystem: m['isSystem'] as bool? ?? false,
      emoji: m['emoji'] as String?,
    );
  }

  /// Maps legacy emoji characters to semantic icon names.
  static String _emojiToIconName(String? emoji) {
    if (emoji == null) return 'event';
    // System-category emoji → iconName (no-op since v1.0.4 we store iconName)
    switch (emoji) {
      case '🍰':
        return 'cake';
      case '💼':
        return 'work';
      case '🏠':
        return 'home';
      default:
        return 'event';
    }
  }
}

/// Converts a category icon name to [IconData] for rendering.
///
/// Uses Material Icons with a consistent stroke weight of 2.0.
///
// Design token aligned with taste-skill:
// Material Icons strokeWidth=2.0, mapped from semantic names.
IconData categoryIconDataFor(String iconName) {
  switch (iconName) {
    case 'cake':
      return Icons.cake_outlined;
    case 'work':
      return Icons.work_outline;
    case 'home':
      return Icons.home_outlined;
    case 'event':
      return Icons.event_outlined;
    default:
      return Icons.label_outline;
  }
}

/// Sentinel class for distinguishing "not provided" from "explicitly null"
class _Unset {
  const _Unset();
}

/// 事件模型（Supabase `events` 表）
class DayEvent {
  /// copyWith 的 nullable 参数默认值
  static const _Unset _unset = _Unset();
  DayEvent({
    required this.id,
    required this.title,
    required this.date,
    required this.category,
    required this.type,
    this.color,
    this.isPinned,
    this.backgroundImage,
    this.reminderJson,
    this.importance = DayEventImportance.normal,
  });

  final String id;
  final String title;
  final String date;
  final String category;
  final String type;
  final String? color;
  final bool? isPinned;
  final String? backgroundImage;
  final Map<String, dynamic>? reminderJson;

  /// [DayEventImportance.normal] 或 [DayEventImportance.hardDeadline]
  final String importance;

  factory DayEvent.fromJson(Map<String, dynamic> json) {
    final rawCat = json['category'] as String? ?? DayEventCategory.life;
    return DayEvent(
      id: json['id'] as String,
      title: json['title'] as String,
      date: json['date'] as String,
      category: DayEventCategory.normalizeFromDb(rawCat),
      type: json['type'] as String,
      color: json['color'] as String?,
      isPinned: json['is_pinned'] as bool? ?? json['isPinned'] as bool? ?? false,
      backgroundImage:
          json['background_image'] as String? ??
          json['backgroundImage'] as String?,
      reminderJson: json['reminder_json'] != null
          ? Map<String, dynamic>.from(json['reminder_json'] as Map)
          : null,
      importance: DayEventImportance.normalize(json['importance'] as String?),
    );
  }

  Map<String, dynamic> toInsertRow() => {
        'id': id,
        'title': title,
        'date': date,
        'category': category,
        'type': type,
        if (color != null) 'color': color,
        'is_pinned': isPinned ?? false,
        if (backgroundImage != null) 'background_image': backgroundImage,
        if (reminderJson != null) 'reminder_json': reminderJson,
        'importance': importance,
      };

  /// update 不含主键
  Map<String, dynamic> toUpdateRow() => {
        'title': title,
        'date': date,
        'category': category,
        'type': type,
        if (color != null) 'color': color,
        'is_pinned': isPinned ?? false,
        if (backgroundImage != null) 'background_image': backgroundImage,
        if (reminderJson != null) 'reminder_json': reminderJson,
        'importance': importance,
      };

  /// 与表单保存的 `reminderJson.enabled` 一致；兼容云端/本地 JSON 中 Bool、字符串或数字。
  static bool isReminderEnabledInJson(Map<String, dynamic>? reminderJson) {
    if (reminderJson == null) return false;
    final v = reminderJson['enabled'];
    if (v == true) return true;
    if (v == false) return false;
    if (v is String) {
      final s = v.trim().toLowerCase();
      return s == 'true' || s == '1' || s == 'yes';
    }
    if (v is num) return v > 0;
    return false;
  }

  DayEvent copyWith({
    String? title,
    String? date,
    String? category,
    String? type,
    Object? color = _unset,
    Object? isPinned = _unset,
    Object? backgroundImage = _unset,
    Object? reminderJson = _unset,
    String? importance,
  }) {
    return DayEvent(
      id: id,
      title: title ?? this.title,
      date: date ?? this.date,
      category: category ?? this.category,
      type: type ?? this.type,
      color: color == _unset ? this.color : color as String?,
      isPinned: isPinned == _unset ? this.isPinned : isPinned as bool?,
      backgroundImage:
          backgroundImage == _unset ? this.backgroundImage : backgroundImage as String?,
      reminderJson:
          reminderJson == _unset ? this.reminderJson : reminderJson as Map<String, dynamic>?,
      importance: importance ?? this.importance,
    );
  }
}

/// 事件强调级别（与 `events.importance` 一致）
abstract final class DayEventImportance {
  static const normal = 'normal';
  static const hardDeadline = 'hardDeadline';

  static String normalize(String? v) =>
      v == hardDeadline ? hardDeadline : normal;

  static bool isHardDeadline(String importance) =>
      normalize(importance) == hardDeadline;
}

/// 需求文档固定三类：纪念日、工作、生活（库存英文键）
class DayEventCategory {
  static const memorial = 'memorial';
  static const work = 'work';
  static const life = 'life';

  static const List<String> all = [memorial, work, life];

  static String normalizeFromDb(String c) {
    if (c.isEmpty) return life;
    switch (c) {
      case memorial:
      case work:
      case life:
        return c;
      case 'Anniversary':
        return memorial;
      case 'Work':
        return work;
      case 'Life':
        return life;
      case 'Other':
        return life;
      default:
        return c;
    }
  }

  /// 无 [EventCategoriesService] 时的展示回退（仅系统三键有中文名）
  static String fallbackLabelZh(String categoryId) {
    switch (categoryId) {
      case memorial:
        return '纪念日';
      case work:
        return '工作';
      case life:
        return '生活';
      default:
        return categoryId;
    }
  }

  static String fallbackIconName(String categoryId) {
    switch (categoryId) {
      case memorial:
        return 'cake';
      case work:
        return 'work';
      case life:
        return 'home';
      default:
        return 'event';
    }
  }

  /// Returns a semantic icon name (not emoji) for the category.
  /// Used as fallback when EventCategoriesService has no entry.
  /// See [EventCategoryDef.iconName] and [categoryIconDataFor].
  static String emoji(String c) {
    return fallbackIconName(normalizeFromDb(c));
  }

  static String fallbackColorHex(String categoryId) {
    switch (categoryId) {
      case memorial:
        return '#f97316';
      case work:
        return '#3b82f6';
      case life:
        return '#16a34a';
      default:
        return '#6366f1';
    }
  }

  static String labelZh(String c) {
    return fallbackLabelZh(normalizeFromDb(c));
  }
}

import 'dart:convert';

import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/shared/utils/sp_utils.dart';

import '../models/event_category_def.dart';

/// 本地持久化的事件分类列表（默认三类 + 用户自定义）
class EventCategoriesService {
  static const _key = 'event_categories_v1';

  List<EventCategoryDef> _cache = [];

  List<EventCategoryDef> get categories => List.unmodifiable(_cache);

  Future<void> ensureLoaded() async {
    await SpUtils.getInstance();
    final raw = SpUtils.getString(_key, defValue: '');
    if (raw == null || raw.isEmpty) {
      _cache = _defaults();
      await _persist();
      return;
    }
    try {
      final list = jsonDecode(raw) as List<dynamic>;
      _cache = list
          .map(
            (e) =>
                EventCategoryDef.fromJson(Map<String, dynamic>.from(e as Map)),
          )
          .toList();
      _ensureSystemPresent();
    } catch (_) {
      _cache = _defaults();
      await _persist();
    }
  }

  void _ensureSystemPresent() {
    final ids = _cache.map((e) => e.id).toSet();
    for (final d in _defaults()) {
      if (!ids.contains(d.id)) {
        _cache.insert(0, d);
      }
    }
  }

  List<EventCategoryDef> _defaults() => [
    const EventCategoryDef(
      id: DayEventCategory.memorial,
      name: '纪念日',
      iconName: 'cake',
      colorHex: '#f97316',
      isSystem: true,
      emoji: '🍰',
    ),
    const EventCategoryDef(
      id: DayEventCategory.work,
      name: '工作',
      iconName: 'work',
      colorHex: '#3b82f6',
      isSystem: true,
      emoji: '💼',
    ),
    const EventCategoryDef(
      id: DayEventCategory.life,
      name: '生活',
      iconName: 'home',
      colorHex: '#16a34a',
      isSystem: true,
      emoji: '🏠',
    ),
  ];

  Future<void> _persist() async {
    final raw = jsonEncode(_cache.map((e) => e.toJson()).toList());
    await SpUtils.putString(_key, raw);
  }

  EventCategoryDef? byId(String id) {
    for (final c in _cache) {
      if (c.id == id) return c;
    }
    return null;
  }

  String labelFor(String categoryId) {
    return byId(categoryId)?.name ??
        DayEventCategory.fallbackLabelZh(categoryId);
  }

  String iconNameFor(String categoryId) {
    return byId(categoryId)?.iconName ??
        DayEventCategory.fallbackIconName(categoryId);
  }

  /// Deprecated alias kept for source compatibility. Use [iconNameFor].
  @Deprecated('Use iconNameFor instead')
  String emojiFor(String categoryId) => iconNameFor(categoryId);

  String colorHexFor(String categoryId) {
    return byId(categoryId)?.colorHex ??
        DayEventCategory.fallbackColorHex(categoryId);
  }

  Future<void> addCustom({
    required String id,
    required String name,
    String iconName = 'event',
    String? emoji,
    String colorHex = '#6366f1',
  }) async {
    await ensureLoaded();
    if (byId(id) != null) return;
    _cache.add(
      EventCategoryDef(
        id: id,
        name: name.trim(),
        iconName: iconName,
        colorHex: colorHex,
        isSystem: false,
        emoji: emoji,
      ),
    );
    await _persist();
  }

  /// 仅删除非系统分类；调用方应保证该分类下无事件
  Future<bool> removeIfCustom(String id) async {
    await ensureLoaded();
    final d = byId(id);
    if (d == null || d.isSystem) return false;
    _cache.removeWhere((e) => e.id == id);
    await _persist();
    return true;
  }
}

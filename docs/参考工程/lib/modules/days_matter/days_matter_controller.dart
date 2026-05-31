import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/services/home_widget_sync_service.dart';
import 'package:till365/core/services/notification_service.dart';
import 'package:till365/core/services/builtin_holiday_events_service.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/infra/repositories/models/day_event.dart';

/// 首页事件列表状态
class DaysMatterController extends GetxController {
  DaysMatterController(this._eventsRepo, this._categories);

  final DayEventsRepository _eventsRepo;
  final EventCategoriesService _categories;

  final events = <DayEvent>[].obs;
  final loading = false.obs;
  /// 非空表示加载失败，值为用户可读的错误信息
  final loadError = Rx<String?>(null);

  /// 本会话内首次 `loadEvents` 完成前为 `true`，用于首页首次全屏视频加载；之后恒为 `false`。
  bool _firstListLoadPending = true;

  /// 是否仍应用「首次列表加载」的 UI（与 [loading] 同时为真时首页可展示视频加载页）。
  bool get eligibleForVideoFirstLoad => _firstListLoadPending;

  /// 倒数本 / 首页筛选：`null` 表示全部，否则为分类 id（含自定义）
  final categoryFilter = Rx<String?>(null);

  /// 首页搜索关键词（按标题过滤）
  final searchQuery = ''.obs;

  void applyCategoryFilter(String? categoryKey) {
    categoryFilter.value = categoryKey;
  }

  void clearCategoryFilter() {
    categoryFilter.value = null;
  }

  void onReady() {
    super.onReady();
    loadEvents();
  }

  Future<void> loadEvents() async {
    loading.value = true;
    loadError.value = null;
    try {
      await BuiltinHolidayEventsService.sync(_eventsRepo);
      final list = await _eventsRepo.list();
      events.assignAll(list);
    } catch (e) {
      loadError.value = e.toString();
    } finally {
      loading.value = false;
      _firstListLoadPending = false;
    }
    try {
      await Modular.get<HomeWidgetSyncService>().syncFromEvents(
        List<DayEvent>.from(events),
      );
    } catch (_) {}
    try {
      await Modular.get<NotificationService>().applyDigestPreferences();
    } catch (_) {}
  }

  /// 重试加载（重新调用 loadEvents，清除错误状态）
  Future<void> retry() async {
    loadError.value = null;
    await loadEvents();
  }

  /// 距今天数绝对值升序
  List<DayEvent> get sortedEvents {
    final copy = List<DayEvent>.from(events);
    copy.sort(_compareByDistanceAndPriority);
    return copy;
  }

  /// 应用 [categoryFilter] 和搜索关键词后的排序列表
  List<DayEvent> get sortedFilteredEvents {
    final f = categoryFilter.value;
    final q = searchQuery.value.trim().toLowerCase();
    var copy = List<DayEvent>.from(events);
    if (f != null) {
      copy = copy.where((e) => e.category == f).toList();
    }
    if (q.isNotEmpty) {
      copy = copy.where((e) => e.title.toLowerCase().contains(q)).toList();
    }
    copy.sort(_compareByDistanceAndPriority);
    return copy;
  }

  /// 共享排序comparator：距今天数 → 硬截止优先 → id确定性tiebreaker
  static int _compareByDistanceAndPriority(DayEvent a, DayEvent b) {
    final da = daysDistanceFromToday(a.date);
    final db = daysDistanceFromToday(b.date);
    if (da != db) return da.compareTo(db);
    final ha = DayEventImportance.isHardDeadline(a.importance) ? 0 : 1;
    final hb = DayEventImportance.isHardDeadline(b.importance) ? 0 : 1;
    if (ha != hb) return ha.compareTo(hb);
    return a.id.compareTo(b.id);
  }

  Future<void> deleteById(String id) async {
    final ok = await _eventsRepo.delete(id);
    if (ok) {
      await BuiltinHolidayEventsService.recordDismiss(id);
      events.removeWhere((e) => e.id == id);
    }
  }

  int countForCategory(String cat) {
    return events.where((e) => e.category == cat).length;
  }

  String colorForCategory(String cat) {
    return _categories.colorHexFor(cat);
  }
}

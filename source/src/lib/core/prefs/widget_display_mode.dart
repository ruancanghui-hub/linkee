/// 桌面小组件主展示策略（与 [UserPrefsService] 持久化字符串对应）。
enum WidgetDisplayMode {
  /// 全部倒计时中，距目标日最近的一条（仍受「今日窗口」外则回退逻辑在同步服务中处理）。
  nearestDeadline,

  /// 与 [buildTodaySummary] 列表首条一致。
  todayWindowFirst,

  /// 优先置顶且在 7 日窗口内；否则回退 [nearestDeadline]。
  pinnedFirst,
}

const String kWidgetDisplayModeNearest = 'nearest';
const String kWidgetDisplayModeTodayFirst = 'today_first';
const String kWidgetDisplayModePinnedFirst = 'pinned_first';

extension WidgetDisplayModeStorage on WidgetDisplayMode {
  String get storageValue => switch (this) {
        WidgetDisplayMode.nearestDeadline => kWidgetDisplayModeNearest,
        WidgetDisplayMode.todayWindowFirst => kWidgetDisplayModeTodayFirst,
        WidgetDisplayMode.pinnedFirst => kWidgetDisplayModePinnedFirst,
      };
}

WidgetDisplayMode parseWidgetDisplayMode(String? raw) {
  switch (raw) {
    case kWidgetDisplayModeTodayFirst:
      return WidgetDisplayMode.todayWindowFirst;
    case kWidgetDisplayModePinnedFirst:
      return WidgetDisplayMode.pinnedFirst;
    case kWidgetDisplayModeNearest:
    default:
      return WidgetDisplayMode.nearestDeadline;
  }
}

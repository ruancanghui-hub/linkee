import 'package:flutter/foundation.dart'
    show TargetPlatform, defaultTargetPlatform, kIsWeb;
import 'package:flutter_modular/flutter_modular.dart';
import 'package:home_widget/home_widget.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/prefs/widget_display_mode.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/core/today/today_summary.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

/// 与 Runner / Android `applicationId` 对应的 App Group 与原生小组件名。
abstract final class Till365HomeWidgetConfig {
  /// 与 `ios/Runner` 的 App Group、`Till365WidgetExtension` entitlements 一致。
  static const appGroupId = 'group.com.nightelf.365till';
  static const androidQualifiedName =
      'com.till365.till365.Till365AppWidgetProvider';
  static const iosWidgetName = 'Till365Widget';
}

/// 将事件摘要写入系统小组件（非 Web）。
class HomeWidgetSyncService {
  /// 在事件列表变更或小组件相关偏好变更后调用。
  Future<void> syncFromEvents(List<DayEvent> events) async {
    if (kIsWeb) return;
    try {
      if (defaultTargetPlatform == TargetPlatform.iOS) {
        await HomeWidget.setAppGroupId(Till365HomeWidgetConfig.appGroupId);
      }
      final prefs = Modular.get<UserPrefsService>();
      final mode = await prefs.getWidgetDisplayMode();
      final featured = pickFeaturedEvent(events, mode);
      final l10n = lookupAppLocalizations(AppLocaleHolder.value);

      if (featured == null) {
        await HomeWidget.saveWidgetData<bool>('has_event', false);
        await HomeWidget.saveWidgetData<String>(
          'title',
          l10n.todaySummaryEmpty,
        );
        await HomeWidget.saveWidgetData<String>('day_label', '');
        await HomeWidget.saveWidgetData<String>('event_id', '');
      } else {
        await HomeWidget.saveWidgetData<bool>('has_event', true);
        await HomeWidget.saveWidgetData<String>(
          'title',
          EventDisplayL10n.eventTitle(featured, l10n),
        );
        await HomeWidget.saveWidgetData<String>(
          'day_label',
          dayDisplayLabelLocalized(featured.date, featured.type, l10n),
        );
        await HomeWidget.saveWidgetData<String>('event_id', featured.id);
      }
      await HomeWidget.saveWidgetData<bool>('stale', false);
      await HomeWidget.updateWidget(
        qualifiedAndroidName: Till365HomeWidgetConfig.androidQualifiedName,
        iOSName: Till365HomeWidgetConfig.iosWidgetName,
      );
    } catch (_) {
      try {
        await HomeWidget.saveWidgetData<bool>('stale', true);
        await HomeWidget.updateWidget(
          qualifiedAndroidName: Till365HomeWidgetConfig.androidQualifiedName,
          iOSName: Till365HomeWidgetConfig.iosWidgetName,
        );
      } catch (_) {}
    }
  }

  /// 应用从冷启动 / 深链恢复后刷新小组件时间线。
  Future<void> touchTimeline() async {
    if (kIsWeb) return;
    try {
      await HomeWidget.updateWidget(
        qualifiedAndroidName: Till365HomeWidgetConfig.androidQualifiedName,
        iOSName: Till365HomeWidgetConfig.iosWidgetName,
      );
    } catch (_) {}
  }
}

/// 小组件主展示事件（与设置中 [WidgetDisplayMode] 一致）。
DayEvent? pickFeaturedEvent(List<DayEvent> events, WidgetDisplayMode mode) {
  final ref = DateTime.now();
  switch (mode) {
    case WidgetDisplayMode.todayWindowFirst:
      final t = buildTodaySummary(events, referenceDay: ref);
      return t.isEmpty ? null : t.first;
    case WidgetDisplayMode.pinnedFirst:
      final t = buildTodaySummary(events, referenceDay: ref);
      final pinned = t.where((e) => e.isPinned == true).toList();
      if (pinned.isNotEmpty) return pinned.first;
      return t.isEmpty ? null : t.first;
    case WidgetDisplayMode.nearestDeadline:
      return _nearestFutureCountdown(events, ref);
  }
}

DayEvent? _nearestFutureCountdown(List<DayEvent> events, DateTime ref) {
  DayEvent? best;
  for (final e in events) {
    if (e.type != DayEventType.countdown) continue;
    final d = signedCalendarDaysUntilTarget(e.date, ref);
    if (d < 0) continue;
    if (best == null) {
      best = e;
      continue;
    }
    final bd = signedCalendarDaysUntilTarget(best.date, ref);
    if (d < bd) {
      best = e;
    } else if (d == bd) {
      final ep = e.isPinned == true;
      final bp = best.isPinned == true;
      if (ep && !bp) best = e;
    }
  }
  return best;
}

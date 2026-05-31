import 'package:till365/core/services/builtin_holiday_events_service.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

/// 存储层标题/分类 id 在界面上的本地化展示（用户自拟标题与自定义分类名不翻译）。
class EventDisplayL10n {
  EventDisplayL10n._();

  static String eventTitle(DayEvent e, AppLocalizations l10n) {
    if (!BuiltinHolidayEventsService.isBuiltinId(e.id)) return e.title;
    if (e.id == BuiltinHolidayEventsService.nextSaturdayId) {
      return l10n.builtinEventNextSaturday;
    }
    if (e.id == BuiltinHolidayEventsService.yearEndId) {
      return l10n.builtinEventYearEnd;
    }
    if (e.id == BuiltinHolidayEventsService.appleFoundedId) {
      return l10n.builtinEventAppleFounded;
    }
    return e.title;
  }

  static String categoryLabel(
    String categoryId,
    AppLocalizations l10n,
    EventCategoriesService cats,
  ) {
    final id = DayEventCategory.normalizeFromDb(categoryId);
    switch (id) {
      case DayEventCategory.memorial:
        return l10n.categoryMemorial;
      case DayEventCategory.work:
        return l10n.categoryWork;
      case DayEventCategory.life:
        return l10n.categoryLife;
      default:
        return cats.byId(categoryId)?.name ??
            DayEventCategory.fallbackLabelZh(categoryId);
    }
  }
}

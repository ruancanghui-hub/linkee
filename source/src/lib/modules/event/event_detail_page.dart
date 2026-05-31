import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/locale/app_locale_holder.dart';
import 'package:lianji/core/locale/event_display_l10n.dart';
import 'package:lianji/core/models/event_category_def.dart';
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/core/date/lunar_helper.dart';
import 'package:lianji/core/services/event_share_service.dart';
import 'package:lianji/core/services/notification_service.dart';
import 'package:lianji/infra/repositories/day_events_repository.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/modules/days_matter/days_matter_controller.dart';
import 'package:lianji/modules/event/event_form_page.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/shared/theme/design_tokens.dart';
import 'package:lianji/shared/ui/fd_nav_bar_back.dart';

/// 通过 id 打开详情（通知点击、冷启动）
class EventDetailByIdPage extends StatelessWidget {
  const EventDetailByIdPage({super.key, required this.eventId});

  final String eventId;

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<List<DayEvent>>(
      future: Modular.get<DayEventsRepository>().list(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          final td = TDTheme.of(context);
          return Scaffold(
            backgroundColor: td.bgColorPage,
            body: Center(
              child: TDCircleIndicator(
                color: td.brandNormalColor,
                size: 28,
              ),
            ),
          );
        }
        DayEvent? ev;
        for (final e in snap.data ?? const <DayEvent>[]) {
          if (e.id == eventId) {
            ev = e;
            break;
          }
        }
        if (ev == null) {
          final td = TDTheme.of(context);
          final l10n = AppLocalizations.of(context);
          return Scaffold(
            backgroundColor: td.bgColorPage,
            appBar: TDNavBar(
              useDefaultBack: false,
              leftBarItems: fdNavBarBackItems(context),
              title: l10n.eventDetailTitle,
              titleColor: td.textColorPrimary,
              backgroundColor: td.bgColorPage,
            ),
            body: Center(
              child: TDText(
                l10n.eventDetailNotFound,
                font: td.fontBodyLarge,
                textColor: td.textColorPrimary,
              ),
            ),
          );
        }
        return EventDetailPage(event: ev);
      },
    );
  }
}

/// 事件详情（需求文档 2.2.1 / 第四节）
class EventDetailPage extends StatefulWidget {
  const EventDetailPage({super.key, required this.event});

  final DayEvent event;

  @override
  State<EventDetailPage> createState() => _EventDetailPageState();
}

class _EventDetailPageState extends State<EventDetailPage> {
  late DayEvent _event;

  @override
  void initState() {
    super.initState();
    _event = widget.event;
  }

  @override
  void didUpdateWidget(covariant EventDetailPage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.event.id != oldWidget.event.id) {
      _event = widget.event;
    }
  }

  /// 当前事件与今天的天数距离
  int get _dist => daysDistanceFromToday(_event.date);

  /// 当前里程碑值
  int get _milestoneValue => calculateMilestone(_dist);

  /// 是否恰好处于标准里程碑距离
  bool get _showMilestoneBadge => _dist == _milestoneValue && _dist > 0;

  Future<void> _refreshEventFromRepo() async {
    final list = await Modular.get<DayEventsRepository>().list();
    for (final e in list) {
      if (e.id == _event.id) {
        if (mounted) setState(() => _event = e);
        return;
      }
    }
  }

  Future<void> _openReminder(BuildContext context) async {
    HapticFeedback.selectionClick();
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(
        builder: (_) =>
            EventFormPage(editing: _event, openReminderSection: true),
      ),
    );
    if (!context.mounted) return;
    if (ok == true) {
      try {
        await Get.find<DaysMatterController>().loadEvents();
      } catch (_) {}
      await _refreshEventFromRepo();
    }
  }

  Future<void> _share(BuildContext context) async {
    HapticFeedback.selectionClick();
    final err = await EventShareService.share(context, _event);
    if (!context.mounted) return;
    if (err != null && err.isNotEmpty) {
      TDToast.showText(err, context: context);
    }
  }

  Future<void> _edit(BuildContext context) async {
    HapticFeedback.selectionClick();
    final ok = await Navigator.of(context).push<bool>(
      MaterialPageRoute(builder: (_) => EventFormPage(editing: _event)),
    );
    if (!context.mounted) return;
    if (ok == true) {
      try {
        await Get.find<DaysMatterController>().loadEvents();
      } catch (_) {}
      await _refreshEventFromRepo();
    }
  }

  String _reminderStatusSubtitle(AppLocalizations l10n) {
    if (!DayEvent.isReminderEnabledInJson(_event.reminderJson)) {
      return l10n.eventDetailNotifyOff;
    }
    final m = _event.reminderJson!;
    final t = m['time'] as String? ?? '09:00';
    return l10n.eventDetailNotifyOn(t);
  }

  @override
  Widget build(BuildContext context) {
    final l10nOuter = AppLocalizations.of(context);
    final label = dayDisplayLabelLocalized(_event.date, _event.type, l10nOuter);
    final special = isSpecialDayLabel(_event.date, _event.type);
    final solar = DateTime.parse(_event.date).toLocal();
    final lunarStr = lunarLabelForSolar(
      DateTime(solar.year, solar.month, solar.day),
    );
    final catSvc = Modular.get<EventCategoriesService>();

    return FutureBuilder<void>(
      future: catSvc.ensureLoaded(),
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return Scaffold(
            backgroundColor: TDTheme.of(context).bgColorPage,
            body: Center(
              child: TDCircleIndicator(
                color: TDTheme.of(context).brandNormalColor,
                size: 28,
              ),
            ),
          );
        }
        final catIconName = catSvc.iconNameFor(_event.category);
        final l10n = AppLocalizations.of(context);
        final catLabel = EventDisplayL10n.categoryLabel(
          _event.category,
          l10n,
          catSvc,
        );

        final td = TDTheme.of(context);
        final cs = Theme.of(context).colorScheme;
        return Scaffold(
          backgroundColor: td.bgColorPage,
          appBar: TDNavBar(
            useDefaultBack: false,
            leftBarItems: fdNavBarBackItems(context),
            title: EventDisplayL10n.eventTitle(_event, l10n),
            titleColor: td.textColorPrimary,
            backgroundColor: td.bgColorPage,
            rightBarItems: [
              TDNavBarItem(
                icon: Icons.ios_share_rounded,
                action: () => _share(context),
              ),
              TDNavBarItem(
                icon: Icons.edit_outlined,
                action: () => _edit(context),
              ),
              TDNavBarItem(
                icon: Icons.delete_outline,
                iconColor: td.errorNormalColor,
                action: () async {
                  HapticFeedback.mediumImpact();
                  final ok = await showDialog<bool>(
                    context: context,
                    builder: (ctx) => TDAlertDialog(
                      title: l10n.eventDetailDeleteTitle,
                      content: l10n.eventDetailDeleteBody,
                      leftBtn: TDDialogButtonOptions(
                        title: l10n.commonCancel,
                        theme: TDButtonTheme.light,
                        action: () => Navigator.pop(ctx, false),
                      ),
                      rightBtn: TDDialogButtonOptions(
                        title: l10n.commonDelete,
                        theme: TDButtonTheme.primary,
                        action: () => Navigator.pop(ctx, true),
                      ),
                    ),
                  );
                  if (ok == true && context.mounted) {
                    await Modular.get<NotificationService>().cancelForEvent(
                      _event.id,
                    );
                    await Get.find<DaysMatterController>().deleteById(_event.id);
                    if (context.mounted) Navigator.of(context).pop();
                  }
                },
              ),
            ],
          ),
          body: ListView(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 24),
            children: [
              Card(
                margin: EdgeInsets.zero,
                elevation: 0,
                color: cs.surfaceContainerLow,
                surfaceTintColor: Colors.transparent,
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                clipBehavior: Clip.antiAlias,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 18, 16, 20),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Row(
                        children: [
                          Icon(
                            categoryIconDataFor(catIconName),
                            size: 26,
                          ),
                          const SizedBox(width: 10),
                          Expanded(
                            child: Text(
                              catLabel,
                              style: TextStyle(
                                fontSize: DsTypography.bodyLg,
                                fontWeight: FontWeight.w600,
                                color: cs.onSurface,
                              ),
                            ),
                          ),
                        ],
                      ),
                      const SizedBox(height: 18),
                      Center(
                        child: special
                            ? Text(
                                label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .displayMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                              )
                            : Text(
                                label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context)
                                    .textTheme
                                    .displayLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      fontSize: 88,
                                    ),
                              ),
                      ),
                      if (_showMilestoneBadge) ...[
                        const SizedBox(height: 6),
                        _MilestoneBadge(milestone: _milestoneValue, l10n: l10n, cs: cs),
                      ],
                      const SizedBox(height: 18),
                      _MetaLine(
                        label: l10n.eventDetailTargetDate,
                        value: DateFormat(
                          'yyyy-MM-dd EEEE',
                          AppLocaleHolder.intlDateFormatLocale,
                        ).format(solar),
                        cs: cs,
                      ),
                      const SizedBox(height: 6),
                      _MetaLine(
                        label: l10n.eventDetailLunar,
                        value: lunarStr,
                        cs: cs,
                        muted: true,
                      ),
                      const SizedBox(height: 6),
                      _MetaLine(
                        label: l10n.eventDetailMode,
                        value: _event.type == DayEventType.countdown
                            ? l10n.eventDetailModeCountdown
                            : l10n.eventDetailModeElapsed,
                        cs: cs,
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Material(
                color: cs.surfaceContainerLow,
                borderRadius: BorderRadius.circular(12),
                clipBehavior: Clip.antiAlias,
                child: ListTile(
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 4,
                  ),
                  leading: Icon(
                    Icons.notifications_outlined,
                    color: cs.primary,
                    size: 22,
                  ),
                  title: Text(
                    l10n.eventDetailReminder,
                    style: TextStyle(
                      fontSize: DsTypography.body,
                      fontWeight: FontWeight.w600,
                      color: cs.onSurface,
                    ),
                  ),
                  subtitle: Text(
                    _reminderStatusSubtitle(l10n),
                    style: TextStyle(
                      fontSize: DsTypography.sm,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  trailing: Icon(
                    Icons.chevron_right,
                    color: cs.onSurfaceVariant,
                    size: 22,
                  ),
                  onTap: () => _openReminder(context),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}

/// 详情页元信息行：左标签右数值，便于扫读（对齐表单卡片信息密度）。
class _MetaLine extends StatelessWidget {
  const _MetaLine({
    required this.label,
    required this.value,
    required this.cs,
    this.muted = false,
  });

  final String label;
  final String value;
  final ColorScheme cs;
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: TextStyle(
              fontSize: DsTypography.sm,
              color: cs.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: DsTypography.body,
              fontWeight: muted ? FontWeight.w400 : FontWeight.w500,
              color: muted ? cs.onSurfaceVariant : cs.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

/// 里程碑徽章：显示 trophy 图标 + 短标签（如 "100d"、"1y"）。
class _MilestoneBadge extends StatelessWidget {
  const _MilestoneBadge({
    required this.milestone,
    required this.l10n,
    required this.cs,
  });

  final int milestone;
  final AppLocalizations l10n;
  final ColorScheme cs;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: l10n.milestoneReached,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
        decoration: BoxDecoration(
          color: cs.primary.withValues(alpha: 0.12),
          borderRadius: BorderRadius.circular(16),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events,
              size: 16,
              color: cs.primary,
            ),
            const SizedBox(width: 4),
            Text(
              _shortLabel(milestone),
              style: TextStyle(
                fontSize: DsTypography.sm,
                fontWeight: FontWeight.w600,
                color: cs.primary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  String _shortLabel(int m) {
    if (m >= 3650) return '${(m / 365).round()}y';
    if (m >= 1000) return '${m}d';
    if (m >= 365) return '1y';
    if (m >= 100) return '${m}d';
    return '${m}d';
  }
}

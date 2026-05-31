import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/models/event_category_def.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/core/date/lunar_helper.dart';
import 'package:till365/core/services/event_share_service.dart';
import 'package:till365/core/services/notification_service.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/modules/days_matter/days_matter_controller.dart';
import 'package:till365/modules/event/event_form_page.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/fd_meta_line.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:till365/shared/ui/fd_error_state.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';
import 'package:till365/shared/ui/event_badges.dart';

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
            body: FdLoadingStateWidget.standard(),
          );
        }
        if (snap.hasError) {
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
            body: FdErrorStateWidget.standard(
              message: l10n.commonLoadFailed,
              onRetry: () => Navigator.of(context).pushReplacement(
                MaterialPageRoute(
                  builder: (_) => EventDetailByIdPage(eventId: eventId),
                ),
              ),
              l10n: l10n,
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

  /// 是否为硬截止事件
  bool get _showHardDeadlineBadge =>
      DayEventImportance.isHardDeadline(_event.importance);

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
    if (_event.reminderJson == null) return l10n.eventDetailNotifyOff;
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
            body: FdLoadingStateWidget.standard(),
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
                    await Get.find<DaysMatterController>().deleteById(
                      _event.id,
                    );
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
                          Icon(categoryIconDataFor(catIconName), size: 26),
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
                                style: Theme.of(context).textTheme.displayMedium
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                    ),
                              )
                            : Text(
                                label,
                                textAlign: TextAlign.center,
                                style: Theme.of(context).textTheme.displayLarge
                                    ?.copyWith(
                                      fontWeight: FontWeight.w900,
                                      fontStyle: FontStyle.italic,
                                      fontSize: 88,
                                    ),
                              ),
                      ),
                      if (_showMilestoneBadge) ...[
                        const SizedBox(height: 6),
                        MilestoneBadge(
                          milestone: _milestoneValue,
                          l10n: l10n,
                          color: cs.primary,
                        ),
                      ],
                      if (_showHardDeadlineBadge) ...[
                        const SizedBox(height: 6),
                        HardDeadlineBadge(
                          l10n: l10n,
                          borderColor: cs.error,
                          backgroundColor: cs.surfaceContainerLow,
                        ),
                      ],
                      const SizedBox(height: 18),
                      FdMetaLine(
                        label: l10n.eventDetailTargetDate,
                        value: DateFormat(
                          'yyyy-MM-dd EEEE',
                          AppLocaleHolder.intlDateFormatLocale,
                        ).format(solar),
                        colorScheme: cs,
                      ),
                      const SizedBox(height: 6),
                      FdMetaLine(
                        label: l10n.eventDetailLunar,
                        value: lunarStr,
                        colorScheme: cs,
                        muted: true,
                      ),
                      const SizedBox(height: 6),
                      FdMetaLine(
                        label: l10n.eventDetailMode,
                        value: _event.type == DayEventType.countdown
                            ? l10n.eventDetailModeCountdown
                            : l10n.eventDetailModeElapsed,
                        colorScheme: cs,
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


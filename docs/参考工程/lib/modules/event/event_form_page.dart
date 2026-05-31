import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, kIsWeb, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:intl/intl.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/deadline/deadline_rhythm_template.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/locale/repo_last_error_localization.dart';
import 'package:till365/core/models/event_category_def.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/widgets/lunar_date_picker_dialog.dart';
import 'package:till365/core/services/calendar_export_service.dart';
import 'package:till365/core/services/notification_service.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/days_matter/days_matter_controller.dart';
import 'package:till365/modules/event/event_reminder_section.dart'
    show EventFormReminderSection, ReminderGateAction, CalendarGateAction;
import 'package:till365/modules/settings/settings_page.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:till365/shared/ui/fd_error_state.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';
import 'package:till365/shared/ui/permission_prompt_dialog.dart';
import 'package:uuid/uuid.dart';

/// 创建 / 编辑事件（需求文档 2.2.1）
class EventFormPage extends StatefulWidget {
  const EventFormPage({
    super.key,
    this.editing,
    this.openReminderSection = false,
    this.initialCategory,
  });

  final DayEvent? editing;

  /// 从详情「设置提醒」进入时展开提醒区
  final bool openReminderSection;

  /// 新建时预选分类（[DayEventCategory] 键）
  final String? initialCategory;

  @override
  State<EventFormPage> createState() => _EventFormPageState();
}

class _EventFormPageState extends State<EventFormPage> {
  static const _titleMax = 20;
  static const List<String> _presetColors = [
    '#ef4444', // red
    '#f97316', // orange
    '#eab308', // yellow
    '#22c55e', // green
    '#14b8a6', // teal
    '#3b82f6', // blue
    '#6366f1', // indigo
    '#a855f7', // purple
    '#ec4899', // pink
    '#6b7280', // gray
    '#1e293b', // slate
    '#ffffff', // white
  ];

  late final TextEditingController _titleCtrl;
  late DateTime _date;
  late String _category;
  String? _selectedColor;
  late String _type;
  late Future<void> _catReady;
  bool _useLunar = false;

  bool _reminderOn = false;
  String _reminderType = 'single';
  TimeOfDay _reminderTime = const TimeOfDay(hour: 9, minute: 0);
  int _advanceDays = 0;

  late String _importance;
  bool _rhythm731Applied = false;

  /// 保存成功后是否写入系统日历（权限在打开开关时已预请求）。
  bool _syncCalendarAfterSave = false;

  /// 保存成功后是否同时写入系统「提醒事项」（仅 iOS；依赖日历开关）。
  bool _syncRemindersAfterSave = false;

  bool get _isIos => !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  /// 防止保存进行中重复触发。
  bool _isSaving = false;

  @override
  void initState() {
    super.initState();
    final e = widget.editing;
    _titleCtrl = TextEditingController(text: e?.title ?? '');
    _date = e != null ? DateTime.parse(e.date).toLocal() : DateTime.now();
    _category = e != null
        ? DayEventCategory.normalizeFromDb(e.category)
        : DayEventCategory.normalizeFromDb(
            widget.initialCategory ?? DayEventCategory.life,
          );
    _type = e?.type ?? DayEventType.countdown;
    _selectedColor = e?.color;
    final reminderJson = e?.reminderJson;
    if (reminderJson != null) {
      _reminderOn = reminderJson['enabled'] == true;
      _reminderType = reminderJson['type'] as String? ?? 'single';
      final t = reminderJson['time'] as String? ?? '09:00';
      final p = t.split(':');
      _reminderTime = TimeOfDay(
        hour: int.tryParse(p[0]) ?? 9,
        minute: p.length > 1 ? (int.tryParse(p[1]) ?? 0) : 0,
      );
      _advanceDays = (reminderJson['advanceDays'] as num?)?.toInt() ?? 0;
    } else if (widget.openReminderSection) {
      _reminderOn = true;
    }
    _importance = DayEventImportance.normalize(widget.editing?.importance);
    final rj = widget.editing?.reminderJson;
    _rhythm731Applied =
        rj != null &&
        rj['rhythmTemplateId'] == DeadlineRhythmTemplate.rhythmTemplateId;
    _catReady = Modular.get<EventCategoriesService>().ensureLoaded();
  }

  @override
  void dispose() {
    _titleCtrl.dispose();
    super.dispose();
  }

  Future<void> _retryCategories() async {
    await Modular.get<EventCategoriesService>().ensureLoaded();
    if (mounted) setState(() {});
  }

  Future<void> _pickSolarDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(1, 1, 1),
      lastDate: DateTime(9999, 12, 31),
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _onReminderSwitchChanged(bool wantOn) async {
    if (!wantOn) {
      setState(() => _reminderOn = false);
      return;
    }

    final prefs = Modular.get<UserPrefsService>();
    if (!await prefs.getNotifyMasterEnabled()) {
      if (!mounted) return;
      final l10n = AppLocalizations.of(context);
      final a = await showPermissionPromptDialog<ReminderGateAction>(
        context: context,
        icon: Icons.notifications_off_outlined,
        title: l10n.permNotifyMasterOffTitle,
        message: l10n.permNotifyMasterOffBody,
        actions: [
          PermissionPromptActionData(
            label: l10n.permGoEnable,
            value: ReminderGateAction.openInAppSettings,
            style: PermissionPromptActionStyle.primary,
          ),
          PermissionPromptActionData(
            label: l10n.commonCancel,
            value: ReminderGateAction.cancel,
            style: PermissionPromptActionStyle.text,
          ),
        ],
      );
      switch (a) {
        case ReminderGateAction.openInAppSettings:
          if (mounted) {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            );
          }
          break;
        case ReminderGateAction.cancel:
        case ReminderGateAction.saveWithoutReminder:
        case ReminderGateAction.openSystemSettings:
        case null:
          break;
      }
      return;
    }

    final notif = Modular.get<NotificationService>();
    final ok = await notif.ensureNotifyPermission();
    if (!mounted) return;
    if (ok) {
      setState(() => _reminderOn = true);
      return;
    }

    final status = await Permission.notification.status;
    final isPermanentlyDenied = status.isPermanentlyDenied;
    if (!mounted) return;
    final l10nN = AppLocalizations.of(context);
    final a = await showPermissionPromptDialog<ReminderGateAction>(
      context: context,
      icon: Icons.notifications_active_outlined,
      title: l10nN.permNeedSystemNotifyTitle,
      message: isPermanentlyDenied
          ? l10nN.permNeedSystemNotifyBodyIos
          : l10nN.permNeedSystemNotifyBodyGeneric,
      actions: [
        PermissionPromptActionData(
          label: l10nN.permOpenSystemSettings,
          value: ReminderGateAction.openSystemSettings,
          style: PermissionPromptActionStyle.primary,
        ),
        PermissionPromptActionData(
          label: l10nN.commonCancel,
          value: ReminderGateAction.cancel,
          style: PermissionPromptActionStyle.text,
        ),
      ],
    );
    switch (a) {
      case ReminderGateAction.openSystemSettings:
        await openAppSettings();
        break;
      case ReminderGateAction.cancel:
      case ReminderGateAction.saveWithoutReminder:
      case ReminderGateAction.openInAppSettings:
      case null:
        break;
    }
  }

  Future<void> _onCalendarSwitchChanged(bool wantOn) async {
    if (kIsWeb) return;
    if (!wantOn) {
      setState(() {
        _syncCalendarAfterSave = false;
        _syncRemindersAfterSave = false;
      });
      return;
    }

    final cal = Modular.get<CalendarExportService>();
    final ok = await cal.ensureCalendarAccessForPreflight();
    if (!mounted) return;
    if (ok) {
      setState(() => _syncCalendarAfterSave = true);
      return;
    }

    final st = await Permission.calendarWriteOnly.status;
    final denied = st.isPermanentlyDenied;
    if (!mounted) return;
    final l10nC = AppLocalizations.of(context);
    final a = await showPermissionPromptDialog<CalendarGateAction>(
      context: context,
      icon: Icons.calendar_month_outlined,
      title: l10nC.permNeedCalendarTitle,
      message: denied
          ? l10nC.permNeedCalendarBodyIos
          : l10nC.permNeedCalendarBodyGeneric,
      actions: [
        PermissionPromptActionData(
          label: l10nC.permOpenSystemSettings,
          value: CalendarGateAction.openSystemSettings,
          style: PermissionPromptActionStyle.primary,
        ),
        PermissionPromptActionData(
          label: l10nC.commonCancel,
          value: CalendarGateAction.cancel,
          style: PermissionPromptActionStyle.text,
        ),
      ],
    );
    switch (a) {
      case CalendarGateAction.openSystemSettings:
        await openAppSettings();
        break;
      case CalendarGateAction.cancel:
      case null:
        break;
    }
  }

  Future<void> _onRemindersSwitchChanged(bool wantOn) async {
    if (!_isIos) return;
    if (!wantOn) {
      setState(() => _syncRemindersAfterSave = false);
      return;
    }

    final cal = Modular.get<CalendarExportService>();
    final ok = await cal.ensureRemindersAccessForPreflight();
    if (!mounted) return;
    if (ok) {
      setState(() => _syncRemindersAfterSave = true);
      return;
    }

    final st = await Permission.reminders.status;
    final denied = st.isPermanentlyDenied;
    if (!mounted) return;
    final l10nR = AppLocalizations.of(context);
    final a = await showPermissionPromptDialog<CalendarGateAction>(
      context: context,
      icon: Icons.alarm_on_outlined,
      title: l10nR.permNeedRemindersTitle,
      message: denied
          ? l10nR.permNeedRemindersBodyIos
          : l10nR.permNeedRemindersBodyGeneric,
      actions: [
        PermissionPromptActionData(
          label: l10nR.permOpenSystemSettings,
          value: CalendarGateAction.openSystemSettings,
          style: PermissionPromptActionStyle.primary,
        ),
        PermissionPromptActionData(
          label: l10nR.commonCancel,
          value: CalendarGateAction.cancel,
          style: PermissionPromptActionStyle.text,
        ),
      ],
    );
    switch (a) {
      case CalendarGateAction.openSystemSettings:
        await openAppSettings();
        break;
      case CalendarGateAction.cancel:
      case null:
        break;
    }
  }

  Future<void> _pickLunarDate() async {
    final picked = await showLunarDatePickerDialog(context, initialDate: _date);
    if (picked != null) setState(() => _date = picked);
  }

  /// [reminderJson] 为 null 表示不保存提醒配置；[abortSave] 为 true 时不应写入数据库（用户取消或先去设置）。
  Future<({Map<String, dynamic>? reminderJson, bool abortSave})>
  _resolveReminderForSave() async {
    if (!_reminderOn) {
      return (reminderJson: null, abortSave: false);
    }

    final prefs = Modular.get<UserPrefsService>();
    final notif = Modular.get<NotificationService>();

    if (!await prefs.getNotifyMasterEnabled()) {
      if (!mounted) {
        return (reminderJson: null, abortSave: true);
      }
      final l10n = AppLocalizations.of(context);
      final a = await showPermissionPromptDialog<ReminderGateAction>(
        context: context,
        icon: Icons.notifications_off_outlined,
        title: l10n.permNotifyMasterOffTitle,
        message: l10n.permNotifyMasterOffSaveBody,
        actions: [
          PermissionPromptActionData(
            label: l10n.permGoEnable,
            value: ReminderGateAction.openInAppSettings,
            style: PermissionPromptActionStyle.primary,
          ),
          PermissionPromptActionData(
            label: l10n.permSaveWithoutReminder,
            value: ReminderGateAction.saveWithoutReminder,
            style: PermissionPromptActionStyle.secondary,
          ),
          PermissionPromptActionData(
            label: l10n.commonCancel,
            value: ReminderGateAction.cancel,
            style: PermissionPromptActionStyle.text,
          ),
        ],
      );
      switch (a) {
        case ReminderGateAction.openInAppSettings:
          if (mounted) {
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(builder: (_) => const SettingsPage()),
            );
          }
          return (reminderJson: null, abortSave: true);
        case ReminderGateAction.saveWithoutReminder:
          return (reminderJson: null, abortSave: false);
        case ReminderGateAction.cancel:
        case null:
        case ReminderGateAction.openSystemSettings:
          return (reminderJson: null, abortSave: true);
      }
    }

    final perm = await notif.ensureNotifyPermission();
    if (perm) {
      final map = <String, dynamic>{
        'enabled': true,
        'type': _reminderType,
        'time':
            '${_reminderTime.hour.toString().padLeft(2, '0')}:${_reminderTime.minute.toString().padLeft(2, '0')}',
        'advanceDays': _advanceDays,
      };
      if (_shouldAttachRhythm731()) {
        map.addAll(
          DeadlineRhythmTemplate.buildReminderPatch(defaultTime: _reminderTime),
        );
      }
      return (reminderJson: map, abortSave: false);
    }

    if (!mounted) {
      return (reminderJson: null, abortSave: true);
    }

    final status = await Permission.notification.status;
    final isPermanentlyDenied = status.isPermanentlyDenied;
    if (!mounted) {
      return (reminderJson: null, abortSave: true);
    }
    final l10nS = AppLocalizations.of(context);
    final a = await showPermissionPromptDialog<ReminderGateAction>(
      context: context,
      icon: Icons.notifications_active_outlined,
      title: l10nS.permNeedNotifyDetailTitle,
      message: isPermanentlyDenied
          ? l10nS.permNeedNotifyDetailBodyIos
          : l10nS.permNeedNotifyDetailBodyGeneric,
      actions: [
        PermissionPromptActionData(
          label: l10nS.permOpenSystemSettings,
          value: ReminderGateAction.openSystemSettings,
          style: PermissionPromptActionStyle.primary,
        ),
        PermissionPromptActionData(
          label: l10nS.permSaveWithoutReminder,
          value: ReminderGateAction.saveWithoutReminder,
          style: PermissionPromptActionStyle.secondary,
        ),
        PermissionPromptActionData(
          label: l10nS.commonCancel,
          value: ReminderGateAction.cancel,
          style: PermissionPromptActionStyle.text,
        ),
      ],
    );
    switch (a) {
      case ReminderGateAction.openSystemSettings:
        await openAppSettings();
        return (reminderJson: null, abortSave: true);
      case ReminderGateAction.saveWithoutReminder:
        return (reminderJson: null, abortSave: false);
      case ReminderGateAction.cancel:
      case null:
      case ReminderGateAction.openInAppSettings:
        return (reminderJson: null, abortSave: true);
    }
  }

  Future<void> _save() async {
    if (_isSaving) return;
    _isSaving = true;
    try {
      HapticFeedback.mediumImpact();
      final l10n = AppLocalizations.of(context);
      final t = _titleCtrl.text.trim();
      if (t.isEmpty) {
        TDToast.showText(l10n.toastEnterEventTitle, context: context);
        return;
      }
      if (t.length > _titleMax) {
        TDToast.showText(l10n.toastTitleMax(_titleMax), context: context);
        return;
      }

      final wantedReminder = _reminderOn;
      final resolved = await _resolveReminderForSave();
      if (resolved.abortSave) {
        return;
      }

      final reminder = resolved.reminderJson;

      final iso = DateTime.utc(
        _date.year,
        _date.month,
        _date.day,
      ).toIso8601String();
      final color = _effectiveColor(Modular.get<EventCategoriesService>());

      final repo = Modular.get<DayEventsRepository>();
      final notif = Modular.get<NotificationService>();
      final prefs = Modular.get<UserPrefsService>();
      final calendarExport = Modular.get<CalendarExportService>();

      DayEvent? saved;
      if (widget.editing == null) {
        final ev = DayEvent(
          id: const Uuid().v4(),
          title: t,
          date: iso,
          category: _category,
          type: _type,
          color: color,
          reminderJson: reminder,
          importance: _importance,
        );
        saved = await repo.insert(ev);
      } else {
        final ev = widget.editing!.copyWith(
          title: t,
          date: iso,
          category: _category,
          type: _type,
          color: color,
          reminderJson: reminder,
          importance: _importance,
        );
        saved = await repo.update(ev);
      }

      if (saved == null) {
        if (mounted) {
          final raw = repo.lastErrorMessage;
          final msg = raw != null && raw.isNotEmpty
              ? localizeRepoLastError(raw, l10n)
              : l10n.toastSaveFailed;
          TDToast.showText(msg, context: context);
        }
        return;
      }

      await notif.syncEventSchedule(
        saved,
        masterEnabled: await prefs.getNotifyMasterEnabled(),
      );

      if (mounted) {
        if (wantedReminder && reminder == null) {
          TDToast.showText(l10n.toastSavedReminderPending, context: context);
        }
        if (!kIsWeb && _syncCalendarAfterSave) {
          final export = await calendarExport.addDayEventToSystemCalendar(
            saved,
            syncReminders: _isIos && _syncRemindersAfterSave,
          );
          if (mounted) {
            if (export.calendarSaved &&
                export.remindersSaved &&
                _isIos &&
                _syncRemindersAfterSave) {
              TDToast.showText(l10n.toastAddedCalReminders, context: context);
            } else if (export.calendarSaved) {
              if (_isIos && _syncRemindersAfterSave && !export.remindersSaved) {
                final code = export.errorCode;
                if (code == 'REMINDERS_PERMISSION_DENIED') {
                  TDToast.showText(
                    l10n.toastAddedCalNoRemindersPerm,
                    context: context,
                  );
                } else if (code == 'REMINDERS_SAVE_FAILED') {
                  TDToast.showText(
                    l10n.toastAddedCalRemindersFail,
                    context: context,
                  );
                } else {
                  TDToast.showText(l10n.toastAddedCal, context: context);
                }
              } else {
                TDToast.showText(l10n.toastAddedCal, context: context);
              }
            } else {
              final code = export.errorCode;
              if (code == 'CALENDAR_PERMISSION_DENIED') {
                TDToast.showText(l10n.toastCalNoPerm, context: context);
              } else {
                TDToast.showText(l10n.toastCalWriteFail, context: context);
              }
            }
          }
        }
        try {
          Get.find<DaysMatterController>().loadEvents();
        } catch (_) {}
        if (mounted) Navigator.of(context).pop(true);
      }
    } finally {
      // Unconditional: ensures _isSaving is always reset even if widget
      // unmounts during an early return. setState on unmounted element is a
      // safe no-op in Flutter.
      setState(() => _isSaving = false);
    }
  }

  String _effectiveColor(EventCategoriesService svc) {
    return _selectedColor ?? svc.colorHexFor(_category);
  }

  String _reminderTypeLabel(AppLocalizations l10n, [String? type]) {
    final t = type ?? _reminderType;
    switch (t) {
      case 'yearly':
        return l10n.repeatYearly;
      case 'monthly':
        return l10n.repeatMonthly;
      case 'weekly':
        return l10n.repeatWeekly;
      case 'daily':
        return l10n.repeatDaily;
      case 'single':
      default:
        return l10n.repeatSingle;
    }
  }

  String _advanceDaysLabel(AppLocalizations l10n) {
    switch (_advanceDays) {
      case 0:
        return l10n.remindSameDay;
      case 1:
        return l10n.remind1DayBefore;
      case 3:
        return l10n.remind3DaysBefore;
      case 7:
        return l10n.remind7DaysBefore;
      default:
        return l10n.remindNDaysBefore(_advanceDays);
    }
  }

  bool _canApplyRhythm731() {
    return _importance == DayEventImportance.hardDeadline &&
        _type == DayEventType.countdown &&
        _reminderType == 'single';
  }

  bool _shouldAttachRhythm731() => _canApplyRhythm731() && _rhythm731Applied;

  bool _importanceIsHard() => _importance == DayEventImportance.hardDeadline;

  String _reminderSummaryLine() {
    final l10n = AppLocalizations.of(context);
    final type = _reminderTypeLabel(l10n);
    final time = MaterialLocalizations.of(
      context,
    ).formatTimeOfDay(_reminderTime);
    final adv = _advanceDaysLabel(l10n);
    return '$type · $time · $adv';
  }

  Future<void> _showReminderDetailSheet() async {
    final cs = Theme.of(context).colorScheme;
    await showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (ctx) {
        final l10n = AppLocalizations.of(ctx);
        return Padding(
          padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(ctx).bottom),
          child: SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(20, 8, 20, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    l10n.eventFormReminderRules,
                    style: TextStyle(
                      fontSize: DsTypography.h3,
                      fontWeight: FontWeight.w700,
                      color: cs.onSurface,
                    ),
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.eventFormRepeat,
                    style: TextStyle(
                      fontSize: DsTypography.sm,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<String>(
                      isExpanded: true,
                      value: _reminderType,
                      items: [
                        for (final key in const [
                          'single',
                          'yearly',
                          'monthly',
                          'weekly',
                          'daily',
                        ])
                          DropdownMenuItem(
                            value: key,
                            child: Text(_reminderTypeLabel(l10n, key)),
                          ),
                      ],
                      onChanged: (v) {
                        if (v == null) return;
                        setState(() {
                          _reminderType = v;
                          if (v != 'single') _rhythm731Applied = false;
                        });
                      },
                    ),
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    title: Text(
                      l10n.eventFormTime,
                      style: TextStyle(
                        fontSize: DsTypography.sm,
                        color: cs.onSurfaceVariant,
                      ),
                    ),
                    subtitle: Text(
                      MaterialLocalizations.of(
                        context,
                      ).formatTimeOfDay(_reminderTime),
                      style: TextStyle(
                        fontSize: DsTypography.bodyLg,
                        fontWeight: FontWeight.w600,
                        color: cs.onSurface,
                      ),
                    ),
                    trailing: Icon(Icons.schedule, color: cs.primary),
                    onTap: () async {
                      final tod = await showTimePicker(
                        context: context,
                        initialTime: _reminderTime,
                      );
                      if (tod != null) setState(() => _reminderTime = tod);
                    },
                  ),
                  const SizedBox(height: 8),
                  Text(
                    l10n.eventFormAdvance,
                    style: TextStyle(
                      fontSize: DsTypography.sm,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 6),
                  DropdownButtonHideUnderline(
                    child: DropdownButton<int>(
                      isExpanded: true,
                      value: _advanceDays,
                      items: [
                        DropdownMenuItem(
                          value: 0,
                          child: Text(l10n.dropdownSameDay),
                        ),
                        DropdownMenuItem(
                          value: 1,
                          child: Text(l10n.dropdown1DayBefore),
                        ),
                        DropdownMenuItem(
                          value: 3,
                          child: Text(l10n.dropdown3DaysBefore),
                        ),
                        DropdownMenuItem(
                          value: 7,
                          child: Text(l10n.dropdown7DaysBefore),
                        ),
                      ],
                      onChanged: (v) {
                        if (v != null) setState(() => _advanceDays = v);
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(ctx),
                    child: Text(l10n.commonDone),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  List<EventCategoryDef> _dropdownCategories(
    EventCategoriesService svc,
    AppLocalizations l10n,
  ) {
    final list = List<EventCategoryDef>.from(svc.categories);
    if (svc.byId(_category) == null && _category.isNotEmpty) {
      list.add(
        EventCategoryDef(
          id: _category,
          name: EventDisplayL10n.categoryLabel(_category, l10n, svc),
          iconName: DayEventCategory.fallbackIconName(_category),
          colorHex: DayEventCategory.fallbackColorHex(_category),
          isSystem: false,
        ),
      );
    }
    return list;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final isEdit = widget.editing != null;
    final td = TDTheme.of(context);
    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: TDNavBar(
        useDefaultBack: false,
        leftBarItems: fdNavBarBackItems(context),
        title: isEdit ? l10n.eventFormTitleEdit : l10n.eventFormTitleCreate,
        titleColor: td.textColorPrimary,
        backgroundColor: td.bgColorPage,
        rightBarItems: [
          TDNavBarItem(
            iconWidget: _isSaving
                ? FdLoadingStateWidget.small(
                    iconSize: 20,
                    iconColor: td.brandNormalColor,
                  )
                : Text(
                    l10n.eventFormSave,
                    style: TextStyle(
                      color: td.brandNormalColor,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
            action: _isSaving ? null : _save,
          ),
        ],
      ),
      body: FutureBuilder<void>(
        future: _catReady,
        builder: (context, snap) {
          if (snap.connectionState != ConnectionState.done) {
            return FdLoadingStateWidget.compact();
          }
          if (snap.hasError) {
            return FdErrorStateWidget.compact(
              message: l10n.commonLoadFailed,
              onRetry: _retryCategories,
              l10n: l10n,
            );
          }
          final catSvc = Modular.get<EventCategoriesService>();
          final dropdownItems = _dropdownCategories(catSvc, l10n);
          final value = dropdownItems.any((e) => e.id == _category)
              ? _category
              : (dropdownItems.isNotEmpty
                    ? dropdownItems.first.id
                    : DayEventCategory.life);

          final cs = Theme.of(context).colorScheme;

          return ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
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
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    TDInput(
                      type: TDInputType.normal,
                      controller: _titleCtrl,
                      leftLabel: l10n.eventFormNameLabel,
                      hintText: l10n.eventFormNameHint,
                      maxLength: _titleMax,
                    ),
                    Divider(
                      height: 1,
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                    ),
                    InkWell(
                      onTap: _useLunar ? _pickLunarDate : _pickSolarDate,
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(12, 10, 8, 10),
                        child: Row(
                          crossAxisAlignment: CrossAxisAlignment.center,
                          children: [
                            Icon(
                              Icons.calendar_today_outlined,
                              size: 20,
                              color: cs.primary,
                            ),
                            const SizedBox(width: 10),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    l10n.eventFormDate,
                                    style: TextStyle(
                                      fontSize: DsTypography.sm,
                                      color: cs.onSurfaceVariant,
                                    ),
                                  ),
                                  Text(
                                    DateFormat('yyyy-MM-dd').format(_date),
                                    style: TextStyle(
                                      fontSize: DsTypography.bodyLg,
                                      fontWeight: FontWeight.w600,
                                      color: cs.onSurface,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Text(
                              l10n.eventFormLunar,
                              style: TextStyle(
                                fontSize: DsTypography.sm,
                                color: cs.onSurfaceVariant,
                              ),
                            ),
                            Transform.scale(
                              scale: 0.85,
                              child: Switch(
                                value: _useLunar,
                                onChanged: (v) => setState(() => _useLunar = v),
                                materialTapTargetSize:
                                    MaterialTapTargetSize.shrinkWrap,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ),
                    Divider(
                      height: 1,
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 4, 12, 0),
                      child: Text(
                        l10n.eventFormCategory,
                        style: TextStyle(
                          fontSize: DsTypography.sm,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: DropdownButtonHideUnderline(
                        child: DropdownButton<String>(
                          value: value,
                          borderRadius: BorderRadius.circular(8),
                          isDense: true,
                          items: dropdownItems
                              .map(
                                (e) => DropdownMenuItem(
                                  value: e.id,
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      Icon(
                                        categoryIconDataFor(e.iconName),
                                        size: 18,
                                        color: cs.onSurface,
                                      ),
                                      const SizedBox(width: 8),
                                      Flexible(
                                        child: Text(
                                          EventDisplayL10n.categoryLabel(
                                            e.id,
                                            l10n,
                                            catSvc,
                                          ),
                                          overflow: TextOverflow.ellipsis,
                                        ),
                                      ),
                                    ],
                                  ),
                                ),
                              )
                              .toList(),
                          onChanged: (v) {
                            if (v != null) setState(() => _category = v);
                          },
                        ),
                      ),
                    ),
                    // Color picker row
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 8, 12, 0),
                      child: Row(
                        children: [
                          Text(
                            l10n.eventFormColorLabel,
                            style: TextStyle(
                              fontSize: DsTypography.sm,
                              color: cs.onSurfaceVariant,
                            ),
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: SingleChildScrollView(
                              scrollDirection: Axis.horizontal,
                              child: Row(
                                children: [
                                  for (final hex in _presetColors)
                                    Padding(
                                      padding: const EdgeInsets.only(right: 8),
                                      child: _ColorChip(
                                        hex: hex,
                                        isSelected: _selectedColor == hex,
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() => _selectedColor = hex);
                                        },
                                      ),
                                    ),
                                  if (_selectedColor != null)
                                    Padding(
                                      padding: const EdgeInsets.only(left: 4),
                                      child: GestureDetector(
                                        onTap: () {
                                          HapticFeedback.selectionClick();
                                          setState(() => _selectedColor = null);
                                        },
                                        child: Container(
                                          padding: const EdgeInsets.symmetric(
                                            horizontal: 8,
                                            vertical: 4,
                                          ),
                                          decoration: BoxDecoration(
                                            borderRadius: BorderRadius.circular(
                                              12,
                                            ),
                                            border: Border.all(
                                              color: cs.outline,
                                            ),
                                          ),
                                          child: Text(
                                            l10n.eventFormColorReset,
                                            style: TextStyle(
                                              fontSize: DsTypography.caption,
                                              color: cs.onSurfaceVariant,
                                            ),
                                          ),
                                        ),
                                      ),
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
                      child: Text(
                        l10n.eventFormTimer,
                        style: TextStyle(
                          fontSize: DsTypography.sm,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(8, 0, 8, 10),
                      child: SegmentedButton<String>(
                        segments: [
                          ButtonSegment<String>(
                            value: DayEventType.countdown,
                            label: Text(l10n.eventFormCountdown),
                          ),
                          ButtonSegment<String>(
                            value: DayEventType.countup,
                            label: Text(l10n.eventFormElapsed),
                          ),
                        ],
                        selected: {_type},
                        onSelectionChanged: (s) {
                          if (s.isEmpty) return;
                          setState(() {
                            _type = s.first;
                            if (_type != DayEventType.countdown) {
                              _rhythm731Applied = false;
                            }
                          });
                        },
                      ),
                    ),
                    SwitchListTile.adaptive(
                      contentPadding: const EdgeInsets.fromLTRB(16, 0, 16, 0),
                      title: Text(l10n.eventFormHardDeadline),
                      subtitle: Text(
                        l10n.eventFormHardDeadlineHint,
                        style: TextStyle(
                          fontSize: DsTypography.sm,
                          color: cs.onSurfaceVariant,
                        ),
                      ),
                      value: _importance == DayEventImportance.hardDeadline,
                      onChanged: (v) {
                        setState(() {
                          _importance = v == true
                              ? DayEventImportance.hardDeadline
                              : DayEventImportance.normal;
                          if (!_importanceIsHard()) {
                            _rhythm731Applied = false;
                          }
                        });
                      },
                    ),
                    if (_importanceIsHard())
                      Padding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            TDButton(
                              size: TDButtonSize.small,
                              theme: _canApplyRhythm731()
                                  ? TDButtonTheme.primary
                                  : TDButtonTheme.light,
                              text: l10n.eventFormApplyRhythm731,
                              onTap: () {
                                if (!_canApplyRhythm731()) return;
                                HapticFeedback.selectionClick();
                                setState(() => _rhythm731Applied = true);
                                TDToast.showText(
                                  l10n.eventFormRhythm731Applied,
                                  context: context,
                                );
                              },
                            ),
                            if (!_canApplyRhythm731())
                              Padding(
                                padding: const EdgeInsets.only(top: 6),
                                child: Text(
                                  l10n.eventFormRhythm731Requires,
                                  style: TextStyle(
                                    fontSize: DsTypography.caption,
                                    color: cs.onSurfaceVariant,
                                  ),
                                ),
                              ),
                          ],
                        ),
                      ),
                    Divider(
                      height: 1,
                      color: cs.outlineVariant.withValues(alpha: 0.5),
                    ),
                    EventFormReminderSection(
                      reminderOn: _reminderOn,
                      reminderType: _reminderType,
                      reminderTime: _reminderTime,
                      advanceDays: _advanceDays,
                      syncCalendarAfterSave: _syncCalendarAfterSave,
                      syncRemindersAfterSave: _syncRemindersAfterSave,
                      onReminderSwitchChanged: _onReminderSwitchChanged,
                      onReminderDetailTap: _showReminderDetailSheet,
                      onCalendarSwitchChanged: _onCalendarSwitchChanged,
                      onRemindersSwitchChanged: _onRemindersSwitchChanged,
                      reminderSummaryLine: _reminderSummaryLine,
                    ),
                  ],
                ),
              ),
            ],
          );
        },
      ),
    );
  }
}

/// A single color circle chip with selection ring.
class _ColorChip extends StatelessWidget {
  const _ColorChip({
    required this.hex,
    required this.isSelected,
    required this.onTap,
  });

  final String hex;
  final bool isSelected;
  final VoidCallback onTap;

  Color _parseHex(String h) {
    var s = h.replaceFirst('#', '');
    if (s.length == 6) s = 'FF$s';
    return Color(int.parse(s, radix: 16));
  }

  @override
  Widget build(BuildContext context) {
    final color = _parseHex(hex);
    final selectedColor = Theme.of(context).colorScheme.primary;
    return GestureDetector(
      onTap: onTap,
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 150),
        width: 28,
        height: 28,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: color,
          border: Border.all(
            color: isSelected ? selectedColor : Colors.transparent,
            width: 2,
          ),
          boxShadow: isSelected
              ? [
                  BoxShadow(
                    color: color.withValues(alpha: 0.4),
                    blurRadius: 6,
                    spreadRadius: 1,
                  ),
                ]
              : null,
        ),
        child: isSelected
            ? Icon(
                Icons.check,
                size: 14,
                color: color.computeLuminance() > 0.5
                    ? Colors.black
                    : Colors.white,
              )
            : null,
      ),
    );
  }
}

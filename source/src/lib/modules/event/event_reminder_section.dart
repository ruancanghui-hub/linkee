import 'package:flutter/foundation.dart' show kIsWeb, defaultTargetPlatform, TargetPlatform;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:lianji/core/services/calendar_export_service.dart';
import 'package:lianji/core/services/notification_service.dart';
import 'package:lianji/core/services/user_prefs_service.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/modules/settings/settings_page.dart';
import 'package:lianji/shared/theme/design_tokens.dart';
import 'package:lianji/shared/ui/permission_prompt_dialog.dart';

/// Gate action results for reminder permission prompts.
enum ReminderGateAction {
  cancel,
  saveWithoutReminder,
  openInAppSettings,
  openSystemSettings,
}

/// Gate action results for calendar/reminders permission prompts.
enum CalendarGateAction {
  cancel,
  openSystemSettings,
}

/// Extracts reminder and calendar sync logic from EventFormPage.
/// Designed to be used as a mixin (with Mixin.of) for stateful widgets.
mixin EventFormReminderLogic {
  // Abstract getters that the host widget must provide
  bool get reminderOn;
  String get reminderType;
  TimeOfDay get reminderTime;
  int get advanceDays;
  bool get syncCalendarAfterSave;
  bool get syncRemindersAfterSave;
  bool get _isIos;

  // Abstract setters that the host widget must provide
  set reminderOn(bool value);
  set reminderType(String value);
  set reminderTime(TimeOfDay value);
  set advanceDays(int value);
  set syncCalendarAfterSave(bool value);
  set syncRemindersAfterSave(bool value);

  // Abstract methods that the host widget must provide
  BuildContext get context;
  bool get mounted;
  void setState(VoidCallback fn);
  AppLocalizations get l10n;

  Future<void> handleReminderSwitchChanged(bool wantOn) async {
    if (!wantOn) {
      setState(() => reminderOn = false);
      return;
    }

    final prefs = Modular.get<UserPrefsService>();
    final navigator = Navigator.of(context);
    if (!await prefs.getNotifyMasterEnabled()) {
      if (!mounted) return;
      // ignore: use_build_context_synchronously  # mounted guard above is directly protective
      final a = await showPermissionPromptDialog<ReminderGateAction>(
        context: context, // ignore: use_build_context_synchronously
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
            await navigator.push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsPage(),
              ),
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
      setState(() => reminderOn = true);
      return;
    }

    final status = await Permission.notification.status;
    final isPermanentlyDenied = status.isPermanentlyDenied;
    if (!mounted) return;
    final l10nN = l10n;
    final a = await showPermissionPromptDialog<ReminderGateAction>(
      context: context, // ignore: use_build_context_synchronously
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

  Future<void> handleCalendarSwitchChanged(bool wantOn) async {
    if (kIsWeb) return;
    if (!wantOn) {
      setState(() {
        syncCalendarAfterSave = false;
        syncRemindersAfterSave = false;
      });
      return;
    }

    final cal = Modular.get<CalendarExportService>();
    final ok = await cal.ensureCalendarAccessForPreflight();
    if (!mounted) return;
    if (ok) {
      setState(() => syncCalendarAfterSave = true);
      return;
    }

    final st = await Permission.calendarWriteOnly.status;
    final denied = st.isPermanentlyDenied;
    if (!mounted) return;
    final l10nC = l10n;
    final a = await showPermissionPromptDialog<CalendarGateAction>(
      context: context, // ignore: use_build_context_synchronously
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

  Future<void> handleRemindersSwitchChanged(bool wantOn) async {
    if (!_isIos) return;
    if (!wantOn) {
      setState(() => syncRemindersAfterSave = false);
      return;
    }

    final cal = Modular.get<CalendarExportService>();
    final ok = await cal.ensureRemindersAccessForPreflight();
    if (!mounted) return;
    if (ok) {
      setState(() => syncRemindersAfterSave = true);
      return;
    }

    final st = await Permission.reminders.status;
    final denied = st.isPermanentlyDenied;
    if (!mounted) return;
    final l10nR = l10n;
    final a = await showPermissionPromptDialog<CalendarGateAction>(
      context: context, // ignore: use_build_context_synchronously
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

  /// Returns reminder config for save, or abort info.
  /// [reminderJson] is null when reminder is disabled.
  /// [abortSave] is true when user should not proceed (e.g., cancelled).
  Future<({Map<String, dynamic>? reminderJson, bool abortSave})>
      resolveReminderForSave() async {
    if (!reminderOn) {
      return (reminderJson: null, abortSave: false);
    }

    final prefs = Modular.get<UserPrefsService>();
    final notif = Modular.get<NotificationService>();
    final navigator = Navigator.of(context);

    if (!await prefs.getNotifyMasterEnabled()) {
      if (!mounted) {
        return (reminderJson: null, abortSave: true);
      }
      final l10n = this.l10n;
      final a = await showPermissionPromptDialog<ReminderGateAction>(
        context: context, // ignore: use_build_context_synchronously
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
            await navigator.push<void>(
              MaterialPageRoute<void>(
                builder: (_) => const SettingsPage(),
              ),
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
      return (
        reminderJson: {
          'enabled': true,
          'type': reminderType,
          'time':
              '${reminderTime.hour.toString().padLeft(2, '0')}:${reminderTime.minute.toString().padLeft(2, '0')}',
          'advanceDays': advanceDays,
        },
        abortSave: false,
      );
    }

    if (!mounted) {
      return (reminderJson: null, abortSave: true);
    }

    final status = await Permission.notification.status;
    final isPermanentlyDenied = status.isPermanentlyDenied;
    if (!mounted) {
      return (reminderJson: null, abortSave: true);
    }
    final l10nS = l10n;
    final a = await showPermissionPromptDialog<ReminderGateAction>(
      context: context, // ignore: use_build_context_synchronously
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

  String reminderSummaryLine() {
    final typeLabel = switch (reminderType) {
      'single' => l10n.eventFormReminderSingle,
      'daily' => l10n.eventFormReminderDaily,
      'weekly' => l10n.eventFormReminderWeekly,
      'monthly' => l10n.eventFormReminderMonthly,
      'yearly' => l10n.eventFormReminderYearly,
      _ => l10n.eventFormReminderSingle,
    };
    final advanceLabel = switch (advanceDays) {
      0 => l10n.dropdownSameDay,
      1 => l10n.dropdown1DayBefore,
      3 => l10n.dropdown3DaysBefore,
      7 => l10n.dropdown7DaysBefore,
      _ => l10n.dropdownSameDay,
    };
    final timeStr = MaterialLocalizations.of(context).formatTimeOfDay(
      reminderTime,
    );
    return '$typeLabel · $advanceLabel · $timeStr';
  }

  /// Builds the reminder detail configuration sheet.
  Future<void> showReminderDetailSheet() async {
    HapticFeedback.selectionClick();
    await showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) {
        return _ReminderDetailSheet(
          reminderType: reminderType,
          reminderTime: reminderTime,
          advanceDays: advanceDays,
          onTypeChanged: (v) => setState(() => reminderType = v),
          onTimeChanged: (v) => setState(() => reminderTime = v),
          onAdvanceChanged: (v) => setState(() => advanceDays = v),
        );
      },
    );
  }
}

/// Bottom sheet for configuring reminder details.
class _ReminderDetailSheet extends StatefulWidget {
  const _ReminderDetailSheet({
    required this.reminderType,
    required this.reminderTime,
    required this.advanceDays,
    required this.onTypeChanged,
    required this.onTimeChanged,
    required this.onAdvanceChanged,
  });

  final String reminderType;
  final TimeOfDay reminderTime;
  final int advanceDays;
  final ValueChanged<String> onTypeChanged;
  final ValueChanged<TimeOfDay> onTimeChanged;
  final ValueChanged<int> onAdvanceChanged;

  @override
  State<_ReminderDetailSheet> createState() => _ReminderDetailSheetState();
}

class _ReminderDetailSheetState extends State<_ReminderDetailSheet> {
  late String _type;
  late TimeOfDay _time;
  late int _advance;

  @override
  void initState() {
    super.initState();
    _type = widget.reminderType;
    _time = widget.reminderTime;
    _advance = widget.advanceDays;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: cs.surface,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(16)),
      ),
      padding: EdgeInsets.only(
        bottom: MediaQuery.of(context).viewInsets.bottom,
      ),
      child: SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                margin: const EdgeInsets.only(top: 12),
                width: 36,
                height: 4,
                decoration: BoxDecoration(
                  color: cs.outlineVariant,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 20, 16, 0),
              child: Text(
                l10n.eventFormReminderDetail,
                style: TextStyle(
                  fontSize: DsTypography.bodyLg,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    l10n.eventFormReminderType,
                    style: TextStyle(
                      fontSize: DsTypography.sm,
                      color: cs.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(height: 8),
                  SegmentedButton<String>(
                    segments: [
                      ButtonSegment<String>(
                        value: 'single',
                        label: Text(
                          l10n.eventFormReminderSingle,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'daily',
                        label: Text(
                          l10n.eventFormReminderDaily,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'weekly',
                        label: Text(
                          l10n.eventFormReminderWeekly,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'monthly',
                        label: Text(
                          l10n.eventFormReminderMonthly,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                      ButtonSegment<String>(
                        value: 'yearly',
                        label: Text(
                          l10n.eventFormReminderYearly,
                          style: const TextStyle(fontSize: 12),
                        ),
                      ),
                    ],
                    selected: {_type},
                    onSelectionChanged: (s) {
                      if (s.isNotEmpty) {
                        widget.onTypeChanged(s.first);
                        setState(() => _type = s.first);
                      }
                    },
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
                      MaterialLocalizations.of(context).formatTimeOfDay(
                        _time,
                      ),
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
                        initialTime: _time,
                      );
                      if (tod != null) {
                        widget.onTimeChanged(tod);
                        setState(() => _time = tod);
                      }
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
                      value: _advance,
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
                        if (v != null) {
                          widget.onAdvanceChanged(v);
                          setState(() => _advance = v);
                        }
                      },
                    ),
                  ),
                  const SizedBox(height: 20),
                  FilledButton(
                    onPressed: () => Navigator.pop(context),
                    child: Text(l10n.commonDone),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Reminder and calendar sync settings section for EventFormPage.
class EventFormReminderSection extends StatelessWidget {
  const EventFormReminderSection({
    super.key,
    required this.reminderOn,
    required this.reminderType,
    required this.reminderTime,
    required this.advanceDays,
    required this.syncCalendarAfterSave,
    required this.syncRemindersAfterSave,
    required this.onReminderSwitchChanged,
    required this.onReminderDetailTap,
    required this.onCalendarSwitchChanged,
    required this.onRemindersSwitchChanged,
    required this.reminderSummaryLine,
  });

  final bool reminderOn;
  final String reminderType;
  final TimeOfDay reminderTime;
  final int advanceDays;
  final bool syncCalendarAfterSave;
  final bool syncRemindersAfterSave;
  final Future<void> Function(bool) onReminderSwitchChanged;
  final VoidCallback onReminderDetailTap;
  final Future<void> Function(bool) onCalendarSwitchChanged;
  final Future<void> Function(bool) onRemindersSwitchChanged;
  final String Function() reminderSummaryLine;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    final isIos = !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

    return Column(
      children: [
        SwitchListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 12,
            vertical: 2,
          ),
          dense: true,
          title: Text(
            l10n.eventFormReminder,
            style: TextStyle(
              fontSize: DsTypography.body,
              fontWeight: FontWeight.w500,
              color: cs.onSurface,
            ),
          ),
          subtitle: Text(
            l10n.eventFormReminderHint,
            style: TextStyle(
              fontSize: DsTypography.sm,
              color: cs.onSurfaceVariant,
            ),
          ),
          value: reminderOn,
          onChanged: (v) async { await onReminderSwitchChanged(v); },
        ),
        if (reminderOn) ...[
          Divider(
            height: 1,
            color: cs.outlineVariant.withValues(alpha: 0.5),
          ),
          ListTile(
            dense: true,
            visualDensity: VisualDensity.compact,
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 4,
            ),
            leading: Icon(
              Icons.edit_notifications_outlined,
              size: 22,
              color: cs.primary,
            ),
            title: Text(
              reminderSummaryLine(),
              style: TextStyle(
                fontSize: DsTypography.body,
                fontWeight: FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
            subtitle: Text(
              l10n.eventFormReminderConfigure,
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
            onTap: onReminderDetailTap,
          ),
        ],
        if (!kIsWeb) ...[
          Divider(
            height: 1,
            color: cs.outlineVariant.withValues(alpha: 0.5),
          ),
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 12,
              vertical: 2,
            ),
            dense: true,
            title: Text(
              l10n.eventFormCalendarAfterSave,
              style: TextStyle(
                fontSize: DsTypography.body,
                fontWeight: FontWeight.w500,
                color: cs.onSurface,
              ),
            ),
            subtitle: Text(
              l10n.eventFormCalendarHint,
              style: TextStyle(
                fontSize: DsTypography.sm,
                color: cs.onSurfaceVariant,
              ),
            ),
            value: syncCalendarAfterSave,
            onChanged: (v) async { await onCalendarSwitchChanged(v); },
          ),
          if (isIos && syncCalendarAfterSave) ...[
            Divider(
              height: 1,
              color: cs.outlineVariant.withValues(alpha: 0.5),
            ),
            SwitchListTile(
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 12,
                vertical: 2,
              ),
              dense: true,
              title: Text(
                l10n.eventFormRemindersIos,
                style: TextStyle(
                  fontSize: DsTypography.body,
                  fontWeight: FontWeight.w500,
                  color: cs.onSurface,
                ),
              ),
              subtitle: Text(
                l10n.eventFormRemindersIosHint,
                style: TextStyle(
                  fontSize: DsTypography.sm,
                  color: cs.onSurfaceVariant,
                ),
              ),
              value: syncRemindersAfterSave,
              onChanged: (v) async { await onRemindersSwitchChanged(v); },
            ),
          ],
        ],
      ],
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/core/locale/app_locale_scope.dart';
import 'package:till365/core/prefs/widget_display_mode.dart';
import 'package:till365/core/services/home_widget_sync_service.dart';
import 'package:till365/core/services/notification_service.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/legal/legal_documents_pages.dart';
import 'package:till365/modules/profile/feedback_submit_page.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:till365/shared/ui/fd_error_state.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';
import 'package:till365/shared/utils/my_utils.dart';

/// 基础设置（需求文档第三节 / 阶段四）
class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  late final UserPrefsService _prefs;
  String _dateOrder = UserPrefsService.dateOrderSolarFirst;
  bool _notifyMaster = true;
  WidgetDisplayMode _widgetMode = WidgetDisplayMode.nearestDeadline;
  bool _digestEnabled = false;
  int _digestMinuteOfDay = 9 * 60;
  String _version = '';
  bool _loading = true;
  String? _loadError;

  static const double _hPad = 16;

  @override
  void initState() {
    super.initState();
    _prefs = Modular.get<UserPrefsService>();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _loadError = null;
    });
    try {
      final o = await _prefs.getDateDisplayOrder();
      final n = await _prefs.getNotifyMasterEnabled();
      final w = await _prefs.getWidgetDisplayMode();
      final d = await _prefs.getDailyDigestEnabled();
      final dm = await _prefs.getDailyDigestMinuteOfDay();
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() {
        _dateOrder = o;
        _notifyMaster = n;
        _widgetMode = w;
        _digestEnabled = d;
        _digestMinuteOfDay = dm;
        _version = '${info.version}+${info.buildNumber}';
        _loading = false;
      });
    } catch (e) {
      MyUtils.log('SettingsPage._load: $e');
      if (!mounted) return;
      setState(() {
        _loadError = e.toString();
        _loading = false;
      });
    }
  }

  Future<void> _syncWidgetFromRepo() async {
    final list = await Modular.get<DayEventsRepository>().list();
    await Modular.get<HomeWidgetSyncService>().syncFromEvents(list);
  }

  String _digestTimeLabel(BuildContext context) {
    final tod = TimeOfDay(
      hour: _digestMinuteOfDay ~/ 60,
      minute: _digestMinuteOfDay % 60,
    );
    return tod.format(context);
  }

  String _widgetModeMenuLabel(AppLocalizations l10n, WidgetDisplayMode m) {
    switch (m) {
      case WidgetDisplayMode.nearestDeadline:
        return l10n.settingsWidgetModeNearest;
      case WidgetDisplayMode.todayWindowFirst:
        return l10n.settingsWidgetModeTodayFirst;
      case WidgetDisplayMode.pinnedFirst:
        return l10n.settingsWidgetModePinnedFirst;
    }
  }

  Widget _sectionLabel(BuildContext context, String text) {
    final cs = Theme.of(context).colorScheme;
    return Padding(
      padding: const EdgeInsets.fromLTRB(_hPad, 8, _hPad, 6),
      child: Text(
        text,
        style: TextStyle(
          fontSize: DsTypography.sm,
          fontWeight: FontWeight.w600,
          color: cs.onSurfaceVariant,
          letterSpacing: 0.8,
        ),
      ),
    );
  }

  Widget _fullBleedCard(BuildContext context, List<Widget> children) {
    final cs = Theme.of(context).colorScheme;
    return Card(
      margin: EdgeInsets.zero,
      elevation: 0,
      color: cs.surfaceContainerLow,
      surfaceTintColor: Colors.transparent,
      shadowColor: Colors.transparent,
      shape: const RoundedRectangleBorder(),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: children,
      ),
    );
  }

  Widget _divider(BuildContext context) => Divider(
    height: 1,
    thickness: 1,
    indent: 56,
    color: Theme.of(context).colorScheme.outlineVariant.withValues(alpha: 0.6),
  );

  /// 不使用 [showAboutDialog]：其内置 [AboutDialog] 会带「查看许可」，按产品要求隐藏。
  void _showAboutAppDialog(BuildContext context, AppLocalizations l10n) {
    final theme = Theme.of(context);
    final mloc = MaterialLocalizations.of(context);
    showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.appNameShort),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l10n.settingsVersion(_version),
                style: theme.textTheme.bodyMedium,
              ),
              const SizedBox(height: 12),
              Text(l10n.copyrightLegalese, style: theme.textTheme.bodySmall),
              const SizedBox(height: 16),
              Text(l10n.settingsAboutBlurb),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(mloc.closeButtonLabel),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    final cs = Theme.of(context).colorScheme;
    final langTag = Localizations.localeOf(context).languageCode == 'zh'
        ? 'zh'
        : 'en';
    final titleStyle = TextStyle(
      fontSize: DsTypography.bodyLg,
      fontWeight: FontWeight.w600,
      color: cs.onSurface,
      height: 1.25,
    );
    final subtitleStyle = TextStyle(
      fontSize: DsTypography.sm,
      color: cs.onSurfaceVariant,
      height: 1.35,
    );

    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: TDNavBar(
        useDefaultBack: false,
        leftBarItems: fdNavBarBackItems(context),
        title: l10n.settingsTitle,
        titleColor: td.textColorPrimary,
        backgroundColor: td.bgColorPage,
      ),
      body: _loading
          ? FdLoadingStateWidget.compact()
          : _loadError != null
              ? FdErrorStateWidget.compact(
                  message: l10n.commonLoadFailed,
                  onRetry: _load,
                  l10n: l10n,
                )
              : ColoredBox(
        color: td.bgColorPage,
        child: ListView(
          padding: const EdgeInsets.only(bottom: 32),
          physics: const AlwaysScrollableScrollPhysics(),
          children: [
            _sectionLabel(context, l10n.settingsSectionLanguage),
            _fullBleedCard(context, [
              Padding(
                padding: const EdgeInsets.fromLTRB(_hPad, 18, _hPad, 18),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: 'en',
                        label: Text(l10n.settingsLanguageEnglish),
                      ),
                      ButtonSegment(
                        value: 'zh',
                        label: Text(l10n.settingsLanguageChinese),
                      ),
                    ],
                    selected: {langTag},
                    onSelectionChanged: (s) async {
                      final v = s.first;
                      HapticFeedback.selectionClick();
                      await AppLocaleScope.of(context).onLocaleChanged(
                        v == 'zh' ? const Locale('zh') : const Locale('en'),
                      );
                      if (mounted) setState(() {});
                    },
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            _sectionLabel(context, l10n.settingsSectionDateDisplay),
            _fullBleedCard(context, [
              Padding(
                padding: const EdgeInsets.fromLTRB(_hPad, 18, _hPad, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.settingsHomeCardOrderTitle, style: titleStyle),
                    const SizedBox(height: 6),
                    Text(
                      l10n.settingsHomeCardOrderSubtitle,
                      style: subtitleStyle,
                    ),
                  ],
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(_hPad, 0, _hPad, 18),
                child: SizedBox(
                  width: double.infinity,
                  child: SegmentedButton<String>(
                    segments: [
                      ButtonSegment(
                        value: UserPrefsService.dateOrderSolarFirst,
                        label: Text(l10n.settingsSolarFirst),
                      ),
                      ButtonSegment(
                        value: UserPrefsService.dateOrderLunarFirst,
                        label: Text(l10n.settingsLunarFirst),
                      ),
                    ],
                    selected: {_dateOrder},
                    onSelectionChanged: (s) async {
                      final v = s.first;
                      HapticFeedback.selectionClick();
                      await _prefs.setDateDisplayOrder(v);
                      if (mounted) setState(() => _dateOrder = v);
                    },
                  ),
                ),
              ),
            ]),
            const SizedBox(height: 16),
            _sectionLabel(context, l10n.settingsSectionNotify),
            _fullBleedCard(context, [
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(_hPad, 14, 12, 14),
                minVerticalPadding: 12,
                title: Text(l10n.settingsNotifyMasterTitle, style: titleStyle),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.settingsNotifyMasterSubtitle,
                    style: subtitleStyle,
                  ),
                ),
                trailing: TDSwitch(
                  isOn: _notifyMaster,
                  onChanged: (v) {
                    HapticFeedback.mediumImpact();
                    Future(() async {
                      await _prefs.setNotifyMasterEnabled(v);
                      if (!v) {
                        await Modular.get<NotificationService>()
                            .cancelAllPendingNotifications();
                        await Modular.get<NotificationService>()
                            .applyDigestPreferences();
                      } else {
                        await Modular.get<NotificationService>()
                            .applyDigestPreferences();
                      }
                      if (mounted) setState(() => _notifyMaster = v);
                    });
                    return true;
                  },
                ),
              ),
            ]),
            const SizedBox(height: 16),
            _sectionLabel(context, l10n.settingsSectionHabitWidget),
            _fullBleedCard(context, [
              Padding(
                padding: const EdgeInsets.fromLTRB(_hPad, 14, _hPad, 8),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(l10n.settingsWidgetModeTitle, style: titleStyle),
                    const SizedBox(height: 10),
                    DropdownButton<WidgetDisplayMode>(
                      isExpanded: true,
                      value: _widgetMode,
                      borderRadius: BorderRadius.circular(8),
                      items: WidgetDisplayMode.values
                          .map(
                            (m) => DropdownMenuItem(
                              value: m,
                              child: Text(_widgetModeMenuLabel(l10n, m)),
                            ),
                          )
                          .toList(),
                      onChanged: (m) async {
                        if (m == null) return;
                        HapticFeedback.selectionClick();
                        await _prefs.setWidgetDisplayMode(m);
                        await _syncWidgetFromRepo();
                        if (mounted) setState(() => _widgetMode = m);
                      },
                    ),
                  ],
                ),
              ),
              _divider(context),
              ListTile(
                contentPadding: const EdgeInsets.fromLTRB(_hPad, 14, 12, 14),
                minVerticalPadding: 12,
                title: Text(l10n.settingsDailyDigestTitle, style: titleStyle),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.settingsDailyDigestSubtitle,
                    style: subtitleStyle,
                  ),
                ),
                trailing: TDSwitch(
                  isOn: _digestEnabled && _notifyMaster,
                  onChanged: (v) {
                    if (!_notifyMaster) return false;
                    HapticFeedback.mediumImpact();
                    Future(() async {
                      await _prefs.setDailyDigestEnabled(v);
                      await Modular.get<NotificationService>()
                          .applyDigestPreferences();
                      if (mounted) setState(() => _digestEnabled = v);
                    });
                    return true;
                  },
                ),
              ),
              if (_digestEnabled && _notifyMaster)
                ListTile(
                  contentPadding: const EdgeInsets.fromLTRB(
                    _hPad,
                    8,
                    _hPad,
                    14,
                  ),
                  title: Text(l10n.settingsDailyDigestTime, style: titleStyle),
                  trailing: Text(
                    _digestTimeLabel(context),
                    style: titleStyle.copyWith(color: cs.primary),
                  ),
                  onTap: () async {
                    HapticFeedback.selectionClick();
                    final initial = TimeOfDay(
                      hour: _digestMinuteOfDay ~/ 60,
                      minute: _digestMinuteOfDay % 60,
                    );
                    final picked = await showTimePicker(
                      context: context,
                      initialTime: initial,
                    );
                    if (picked == null || !mounted) return;
                    final mins = picked.hour * 60 + picked.minute;
                    await _prefs.setDailyDigestMinuteOfDay(mins);
                    await Modular.get<NotificationService>()
                        .applyDigestPreferences();
                    setState(() => _digestMinuteOfDay = mins);
                  },
                ),
            ]),
            const SizedBox(height: 16),
            _sectionLabel(context, l10n.settingsSectionLegal),
            _fullBleedCard(context, [
              _linkTile(
                context,
                icon: Icons.privacy_tip_outlined,
                title: l10n.settingsPrivacy,
                titleStyle: titleStyle,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const PrivacyPolicyPage(),
                    ),
                  );
                },
              ),
              _divider(context),
              _linkTile(
                context,
                icon: Icons.article_outlined,
                title: l10n.settingsTerms,
                titleStyle: titleStyle,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const TermsOfServicePage(),
                    ),
                  );
                },
              ),
              _divider(context),
              _linkTile(
                context,
                icon: Icons.feedback_outlined,
                title: l10n.settingsFeedback,
                titleStyle: titleStyle,
                onTap: () {
                  HapticFeedback.selectionClick();
                  Navigator.of(context).push<void>(
                    MaterialPageRoute<void>(
                      builder: (_) => const FeedbackSubmitPage(),
                    ),
                  );
                },
              ),
            ]),
            const SizedBox(height: 16),
            _sectionLabel(context, l10n.settingsSectionAbout),
            _fullBleedCard(context, [
              ListTile(
                contentPadding: const EdgeInsets.symmetric(
                  horizontal: _hPad,
                  vertical: 10,
                ),
                minVerticalPadding: 14,
                title: Text(l10n.settingsAboutApp, style: titleStyle),
                subtitle: Padding(
                  padding: const EdgeInsets.only(top: 6),
                  child: Text(
                    l10n.settingsVersion(_version),
                    style: subtitleStyle,
                  ),
                ),
                trailing: Icon(
                  Icons.info_outline_rounded,
                  color: cs.onSurfaceVariant,
                  size: 26,
                ),
                onTap: () {
                  HapticFeedback.selectionClick();
                  _showAboutAppDialog(context, l10n);
                },
              ),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _linkTile(
    BuildContext context, {
    required IconData icon,
    required String title,
    required TextStyle titleStyle,
    required VoidCallback onTap,
  }) {
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(
        horizontal: _hPad,
        vertical: 6,
      ),
      minVerticalPadding: 14,
      leading: Icon(icon, size: 26, color: cs.primary),
      title: Text(title, style: titleStyle),
      trailing: Icon(
        Icons.chevron_right_rounded,
        color: cs.onSurfaceVariant,
        size: 26,
      ),
      onTap: onTap,
    );
  }
}

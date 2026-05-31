import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart' as fm;
import 'package:get/get.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/date/timezone_bootstrap.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:home_widget/home_widget.dart';
import 'package:till365/core/services/home_widget_sync_service.dart';
import 'package:till365/core/services/notification_service.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/core/services/user_service.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/days_matter/days_matter_controller.dart';
import 'package:till365/modules/event/event_detail_page.dart';
import 'package:till365/modules/event/event_form_page.dart';
import 'package:till365/modules/main/categories_tab.dart';
import 'package:till365/modules/main/dashboard_tab.dart';
import 'package:till365/modules/main/history_tab.dart';
import 'package:till365/modules/main/profile_tab.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/app_tab_icons.dart';
import 'package:till365/shared/ui/fd_shell_nav.dart';
import 'package:till365/shared/ui/fd_side_panel.dart';
import 'package:till365/shared/utils/app_utils.dart';
import 'package:till365/modules/settings/settings_page.dart';
import 'package:till365/modules/today/today_summary_page.dart';
import 'package:till365/modules/date_calculator/date_calculator_page.dart';
import 'package:till365/modules/milestone/milestone_page.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

class MainPage extends StatefulWidget {
  const MainPage({super.key});
  @override
  State<MainPage> createState() => _MainPageState();
}

class _MainPageState extends State<MainPage> with WidgetsBindingObserver {
  late final DaysMatterController _c;
  late final EventCategoriesService _eventCategories;
  int _tabIndex = 0;
  String _dateOrder = UserPrefsService.dateOrderSolarFirst;
  StreamSubscription<Uri?>? _homeWidgetUriSub;

  static const double _bottomTabIconSize = 32;
  static const double _bottomTabBarHeight = 54;
  static const Color _bottomTabIconSelectedColor = Colors.white;
  static const Color _bottomTabIconUnselectedColor = Color(0x8CFFFFFF);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _eventCategories = fm.Modular.get<EventCategoriesService>();
    _c = Get.put(
      DaysMatterController(
        fm.Modular.get<DayEventsRepository>(),
        _eventCategories,
      ),
    );
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await _eventCategories.ensureLoaded();
      await ensureLocalTimeZone();
      final notif = fm.Modular.get<NotificationService>();
      notif.onOpenEventFromNotification = _openEventFromNotification;
      notif.onOpenDigestNotification = _openDigestFromNotification;
      await notif.ensureInitialized();
      await notif.consumeLaunchNotification();
      if (!kIsWeb) {
        await _setupHomeWidgetLaunchHandling();
      }
    });
    _loadPrefs();
  }

  @override
  void dispose() {
    _homeWidgetUriSub?.cancel();
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) {
      _c.loadEvents();
      if (!kIsWeb) {
        unawaited(fm.Modular.get<HomeWidgetSyncService>().touchTimeline());
      }
    }
  }

  Future<void> _setupHomeWidgetLaunchHandling() async {
    try {
      final initial = await HomeWidget.initiallyLaunchedFromHomeWidget();
      if (mounted) _handleTill365DeepLink(initial);
      _homeWidgetUriSub = HomeWidget.widgetClicked.listen((uri) {
        if (mounted) _handleTill365DeepLink(uri);
      });
    } catch (_) {}
  }

  void _handleTill365DeepLink(Uri? uri) {
    if (uri == null || !mounted) return;
    if (uri.scheme != 'till365') return;
    final host = uri.host;
    if (host == 'today') {
      Navigator.of(context).push<void>(
        MaterialPageRoute<void>(builder: (_) => const TodaySummaryPage()),
      );
      return;
    }
    if (host == 'event') {
      final id = uri.queryParameters['id'];
      if (id != null && id.isNotEmpty) {
        _openEventFromNotification(id);
      }
    }
  }

  void _openDigestFromNotification() {
    if (!mounted) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const TodaySummaryPage()),
    );
  }

  void _openEventFromNotification(String eventId) {
    if (!mounted) return;
    Navigator.of(context).push<void>(
      MaterialPageRoute<void>(
        builder: (_) => EventDetailByIdPage(eventId: eventId),
      ),
    );
  }

  Future<void> _loadPrefs() async {
    final o = await fm.Modular.get<UserPrefsService>().getDateDisplayOrder();
    if (mounted) setState(() => _dateOrder = o);
  }

  String _appBarTitle(AppLocalizations l10n) {
    switch (_tabIndex) {
      case 0:
        return l10n.appBarTitleDays;
      case 1:
        return l10n.appBarTitleBook;
      case 2:
        return l10n.appBarTitleHistory;
      case 3:
        return l10n.appBarTitleProfile;
      default:
        return l10n.appBarTitleDefault;
    }
  }

  Future<void> _openSettings() async {
    HapticFeedback.selectionClick();
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const SettingsPage()));
    await _loadPrefs();
  }

  Future<void> _openCalc() async {
    HapticFeedback.selectionClick();
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const DateCalculatorPage()));
  }

  Future<void> _openMilestone() async {
    HapticFeedback.selectionClick();
    await Navigator.of(context).push<void>(
      MaterialPageRoute<void>(builder: (_) => const MilestonePage()),
    );
  }

  Future<void> _openCreate() async {
    HapticFeedback.mediumImpact();
    await Navigator.of(
      context,
    ).push<void>(MaterialPageRoute(builder: (_) => const EventFormPage()));
  }

  Future<void> _confirmDelete(DayEvent e) async {
    HapticFeedback.mediumImpact();
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => TDAlertDialog(
        title: l10n.deleteEventTitle,
        content: l10n.deleteEventBody(EventDisplayL10n.eventTitle(e, l10n)),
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
    if (ok == true && mounted) {
      await fm.Modular.get<NotificationService>().cancelForEvent(e.id);
      await _c.deleteById(e.id);
    }
  }

  PreferredSizeWidget _mainAppBar({
    required TDThemeData td,
    required bool wide,
    required AppLocalizations l10n,
  }) {
    return TDNavBar(
      useDefaultBack: false,
      backgroundColor: td.bgColorPage,
      leftBarItems: (!wide && _tabIndex == 0)
          ? [
              TDNavBarItem(
                iconWidget: Image.asset(
                  AppTabIcons.list,
                  height: 44,
                  width: 44,
                  color: td.textColorPrimary,
                ),
                action: () => setState(() => _tabIndex = 1),
              ),
            ]
          : null,
      titleWidget: _tabIndex == 0
          ? Obx(() {
              final f = _c.categoryFilter.value;
              final titleText = f != null
                  ? l10n.appBarFiltered(
                      EventDisplayL10n.categoryLabel(f, l10n, _eventCategories),
                    )
                  : l10n.appBarTitleDays;
              return SizedBox(
                height: 40,
                child: Center(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Text(
                        titleText,
                        maxLines: 1,
                        softWrap: false,
                        overflow: TextOverflow.ellipsis,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          color: td.textColorPrimary,
                          fontWeight: FontWeight.w600,
                          fontSize: DsTypography.body,
                          height: 1.15,
                        ),
                      ),
                    ),
                  ),
                ),
              );
            })
          : Text(
              _appBarTitle(l10n),
              style: TextStyle(
                color: td.textColorPrimary,
                fontSize: DsTypography.headlineMinor,
                fontWeight: FontWeight.w700,
              ),
            ),
      title: null,
      titleColor: td.textColorPrimary,
      rightBarItems: [
        if (_tabIndex == 0)
          TDNavBarItem(
            iconWidget: appTabIconAsset(
              AppTabIcons.add,
              td.textColorPrimary,
              size: 44,
            ),
            action: _openCreate,
          ),
        if (_tabIndex == 1)
          TDNavBarItem(icon: Icons.settings_outlined, action: _openSettings),
      ],
    );
  }

  Widget _mainTabBody(UserService user) {
    return IndexedStack(
      index: _tabIndex,
      children: [
        DashboardTab(
          c: _c,
          dateOrder: _dateOrder,
          parseHex: AppUtils.parseHexColor,
          onOpenDetail: (e) {
            HapticFeedback.selectionClick();
            Navigator.of(context).push<void>(
              MaterialPageRoute(builder: (_) => EventDetailPage(event: e)),
            );
          },
          onConfirmDelete: _confirmDelete,
        ),
        CategoriesTab(
          c: _c,
          eventCategories: _eventCategories,
          onOpenCalculator: _openCalc,
          onOpenMilestone: _openMilestone,
          onSelectCategory: (String? categoryKey) {
            _c.applyCategoryFilter(categoryKey);
            setState(() => _tabIndex = 0);
          },
          onCreateWithCategory: (String categoryKey) async {
            HapticFeedback.mediumImpact();
            await Navigator.of(context).push<void>(
              MaterialPageRoute<void>(
                builder: (_) => EventFormPage(initialCategory: categoryKey),
              ),
            );
          },
        ),
        const HistoryTab(),
        ProfileTab(user: user, onOpenSettings: _openSettings),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final user = fm.Modular.get<UserService>();
    final td = TDTheme.of(context);
    final wide = MediaQuery.sizeOf(context).width >= DsBreakpoints.wideShell;
    final body = _mainTabBody(user);

    if (wide) {
      return Scaffold(
        backgroundColor: td.bgColorPage,
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            FdShellNav(
              selectedIndex: _tabIndex.clamp(0, 3),
              onSelect: (i) => setState(() => _tabIndex = i),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: td.componentStrokeColor,
            ),
            Expanded(
              child: Column(
                children: [
                  _mainAppBar(td: td, wide: true, l10n: l10n),
                  Expanded(child: body),
                ],
              ),
            ),
            VerticalDivider(
              width: 1,
              thickness: 1,
              color: td.componentStrokeColor,
            ),
            FdSidePanel(user: user, onOpenSettings: _openSettings),
          ],
        ),
      );
    }

    final bottomTabInk = td.brandNormalColor.withValues(alpha: 0.22);
    final recordDayAsset = AppTabIcons.recordDayForLocale(
      Localizations.localeOf(context),
    );

    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: _mainAppBar(td: td, wide: false, l10n: l10n),
      body: body,
      bottomNavigationBar: TDBottomTabBar(
        TDBottomTabBarBasicType.icon,
        componentType: TDBottomTabBarComponentType.normal,
        barHeight: _bottomTabBarHeight,
        needInkWell: true,
        selectedBgColor: bottomTabInk,
        useVerticalDivider: false,
        useSafeArea: true,
        showTopBorder: true,
        topBorder: BorderSide(color: td.componentStrokeColor, width: 1.5),
        currentIndex: _tabIndex.clamp(0, 3),
        backgroundColor: td.bgColorPage,
        navigationTabs: [
          TDBottomTabBarTabConfig(
            onTap: () => setState(() => _tabIndex = 0),
            selectedIcon: appTabIconAsset(
              AppTabIcons.calendar,
              _bottomTabIconSelectedColor,
              size: _bottomTabIconSize,
            ),
            unselectedIcon: appTabIconAsset(
              AppTabIcons.calendar,
              _bottomTabIconUnselectedColor,
              size: _bottomTabIconSize,
            ),
          ),
          TDBottomTabBarTabConfig(
            onTap: () => setState(() => _tabIndex = 1),
            selectedIcon: appTabIconAsset(
              AppTabIcons.countdownBook,
              _bottomTabIconSelectedColor,
              size: _bottomTabIconSize,
            ),
            unselectedIcon: appTabIconAsset(
              AppTabIcons.countdownBook,
              _bottomTabIconUnselectedColor,
              size: _bottomTabIconSize,
            ),
          ),
          TDBottomTabBarTabConfig(
            onTap: () => setState(() => _tabIndex = 2),
            selectedIcon: appTabIconAsset(
              recordDayAsset,
              _bottomTabIconSelectedColor,
              size: _bottomTabIconSize,
            ),
            unselectedIcon: appTabIconAsset(
              recordDayAsset,
              _bottomTabIconUnselectedColor,
              size: _bottomTabIconSize,
            ),
          ),
          TDBottomTabBarTabConfig(
            onTap: () => setState(() => _tabIndex = 3),
            selectedIcon: appTabIconAsset(
              AppTabIcons.profile,
              _bottomTabIconSelectedColor,
              size: _bottomTabIconSize,
            ),
            unselectedIcon: appTabIconAsset(
              AppTabIcons.profile,
              _bottomTabIconUnselectedColor,
              size: _bottomTabIconSize,
            ),
          ),
        ],
      ),
    );
  }
}

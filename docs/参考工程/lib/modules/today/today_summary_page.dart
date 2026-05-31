import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/date/lunar_helper.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/services/user_prefs_service.dart';
import 'package:till365/core/today/today_summary.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/days_matter/days_matter_controller.dart';
import 'package:till365/modules/event/event_detail_page.dart';
import 'package:till365/modules/event/event_form_page.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:till365/shared/ui/fd_empty_state.dart';
import 'package:till365/shared/ui/fd_error_state.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';
import 'package:till365/shared/ui/event_badges.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 今日聚合（习惯化展示层）：7 天内倒数 + 置顶排序。
class TodaySummaryPage extends StatefulWidget {
  const TodaySummaryPage({super.key});

  @override
  State<TodaySummaryPage> createState() => _TodaySummaryPageState();
}

class _TodaySummaryPageState extends State<TodaySummaryPage> {
  late final DaysMatterController _c;
  late final UserPrefsService _prefs;
  bool _showAllBooks = true;
  bool _prefsLoaded = false;

  @override
  void initState() {
    super.initState();
    _c = Get.find<DaysMatterController>();
    _prefs = Modular.get<UserPrefsService>();
    _loadPrefs();
  }

  Future<void> _loadPrefs() async {
    final v = await _prefs.getTodaySummaryShowAllBooks();
    if (mounted) {
      setState(() {
        _showAllBooks = v;
        _prefsLoaded = true;
      });
    }
  }

  Future<void> _setShowAllBooks(bool v) async {
    await _prefs.setTodaySummaryShowAllBooks(v);
    if (mounted) setState(() => _showAllBooks = v);
  }

  String? _categoryFilterForSummary() {
    if (_showAllBooks) return null;
    return _c.categoryFilter.value;
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    return Scaffold(
      backgroundColor: td.bgColorPage,
      appBar: TDNavBar(
        useDefaultBack: false,
        leftBarItems: fdNavBarBackItems(context),
        title: l10n.todaySummaryTitle,
        titleColor: td.textColorPrimary,
        backgroundColor: td.bgColorPage,
      ),
      body: !_prefsLoaded
          ? FdLoadingStateWidget.standard()
          : Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                SwitchListTile(
                  title: Text(l10n.todaySummaryShowAllCategories),
                  subtitle: Text(
                    l10n.todaySummaryOnlyCurrentCategory,
                    style: TextStyle(
                      fontSize: DsTypography.sm,
                      color: td.textColorPlaceholder,
                    ),
                  ),
                  value: _showAllBooks,
                  onChanged: _setShowAllBooks,
                ),
                const Divider(height: 1),
                Expanded(
                  child: Obx(() {
                    if (_c.loading.value) {
                      return FdLoadingStateWidget.standard();
                    }
                    // Error state: show error card with retry button
                    if (_c.loadError.value != null) {
                      return FdErrorStateWidget.standard(
                        message: l10n.commonLoadFailed,
                        secondaryMessage: l10n.todaySummaryEmpty,
                        onRetry: _c.retry,
                        l10n: l10n,
                      );
                    }
                    final list = buildTodaySummary(
                      _c.events,
                      categoryId: _categoryFilterForSummary(),
                    );
                    if (list.isEmpty) {
                      return FdEmptyStateWidget.standard(
                        message: l10n.todaySummaryEmpty,
                        icon: Icons.event_note_outlined,
                        actionLabel: l10n.todaySummaryCreateEvent,
                        onAction: () async {
                          await Navigator.of(context).push<void>(
                            MaterialPageRoute<void>(
                              builder: (_) => const EventFormPage(),
                            ),
                          );
                          await _c.loadEvents();
                        },
                        l10n: l10n,
                      );
                    }
                    return ListView.separated(
                      padding: const EdgeInsets.symmetric(
                        vertical: 8,
                        horizontal: DsSpacing.shell,
                      ),
                      itemCount: list.length,
                      separatorBuilder: (_, _) => const SizedBox(height: 8),
                      itemBuilder: (context, i) {
                        final e = list[i];
                        return _TodaySummaryTile(
                          event: e,
                          onTap: () {
                            Navigator.of(context).push<void>(
                              MaterialPageRoute<void>(
                                builder: (_) =>
                                    EventDetailByIdPage(eventId: e.id),
                              ),
                            );
                          },
                        );
                      },
                    );
                  }),
                ),
              ],
            ),
    );
  }
}

class _TodaySummaryTile extends StatelessWidget {
  const _TodaySummaryTile({required this.event, required this.onTap});

  final DayEvent event;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final td = TDTheme.of(context);
    final label = dayDisplayLabelLocalized(event.date, event.type, l10n);
    final special = isSpecialDayLabel(event.date, event.type);
    final solar = DateTime.parse(event.date).toLocal();
    final solarLine = DateFormat(
      'yyyy-MM-dd',
      AppLocaleHolder.intlDateFormatLocale,
    ).format(solar);
    final lunarLine = lunarLabelForSolar(solar);
    final dist = daysDistanceFromToday(event.date);
    final milestone = calculateMilestone(dist);
    final showMilestoneBadge = milestone == dist && dist > 0;
    final showHardDeadlineBadge =
        DayEventImportance.isHardDeadline(event.importance);

    return Material(
      color: td.bgColorContainer,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: onTap,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        if (event.isPinned == true) ...[
                          Icon(
                            Icons.push_pin,
                            size: 16,
                            color: td.brandNormalColor,
                          ),
                          const SizedBox(width: 6),
                        ],
                        Expanded(
                          child: Text(
                            EventDisplayL10n.eventTitle(event, l10n),
                            maxLines: 2,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: DsTypography.body,
                              color: td.textColorPrimary,
                            ),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '$solarLine · $lunarLine',
                      style: TextStyle(
                        fontSize: DsTypography.sm,
                        color: td.textColorPlaceholder,
                      ),
                    ),
                    if (showMilestoneBadge || showHardDeadlineBadge) ...[
                      const SizedBox(height: 6),
                      Row(
                        children: [
                          if (showMilestoneBadge) ...[
                            MilestoneBadge(
                              milestone: milestone,
                              l10n: l10n,
                              color: td.brandNormalColor,
                            ),
                            if (showHardDeadlineBadge)
                              const SizedBox(width: 4),
                          ],
                          if (showHardDeadlineBadge)
                            HardDeadlineBadge(
                              l10n: l10n,
                              borderColor: td.errorNormalColor,
                              backgroundColor: td.bgColorContainer,
                            ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
              const SizedBox(width: 12),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w900,
                  fontSize: special
                      ? DsTypography.headlineMinor
                      : DsTypography.hero,
                  fontStyle: FontStyle.italic,
                  color: td.textColorPrimary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

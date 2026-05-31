import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/date/lunar_helper.dart';
import 'package:lianji/core/locale/app_locale_holder.dart';
import 'package:lianji/core/locale/event_display_l10n.dart';
import 'package:lianji/core/services/user_prefs_service.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/modules/days_matter/days_matter_controller.dart';
import 'package:lianji/modules/today/today_summary_page.dart';
import 'package:lianji/shared/theme/design_tokens.dart';
import 'package:lianji/shared/ui/kling_calendar_video_loader.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 首页事件卡片中间天数：单行展示，窄卡时整体缩小而非换行。
Widget _dashboardEventDayCount(
  BuildContext context,
  String label,
  bool special,
) {
  final textStyle = special
      ? Theme.of(context).textTheme.displayMedium?.copyWith(
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          height: 1.05,
        )
      : Theme.of(context).textTheme.displayLarge?.copyWith(
          fontWeight: FontWeight.w900,
          fontStyle: FontStyle.italic,
          fontSize: DsTypography.hero,
          height: 1.05,
        );
  return Padding(
    padding: const EdgeInsets.symmetric(horizontal: 4),
    child: FittedBox(
      fit: BoxFit.scaleDown,
      alignment: Alignment.center,
      child: Text(
        label,
        maxLines: 1,
        softWrap: false,
        textAlign: TextAlign.center,
        style: textStyle,
      ),
    ),
  );
}

/// 日历撕页顶部左右「装订孔」，颜色与列表页背景一致，透出底页感。
const double _kDashboardCalendarHoleSize = 16;

Widget _dashboardTitleCalendarHole(Color pageBackground) {
  return Container(
    width: _kDashboardCalendarHoleSize,
    height: _kDashboardCalendarHoleSize,
    decoration: BoxDecoration(color: pageBackground, shape: BoxShape.circle),
  );
}

/// 倒数日 Tab（首页第一 Tab）
class DashboardTab extends StatelessWidget {
  const DashboardTab({
    super.key,
    required this.c,
    required this.dateOrder,
    required this.parseHex,
    required this.onOpenDetail,
    required this.onConfirmDelete,
  });

  final DaysMatterController c;
  final String dateOrder;
  final Color Function(String) parseHex;
  final void Function(DayEvent) onOpenDetail;
  final Future<void> Function(DayEvent) onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    return Column(
      children: [
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DsSpacing.shell,
            DsSpacing.xs,
            DsSpacing.shell,
            0,
          ),
          child: Align(
            alignment: Alignment.centerLeft,
            child: TDButton(
              size: TDButtonSize.small,
              theme: TDButtonTheme.light,
              icon: Icons.today_rounded,
              text: l10n.dashboardTodaySummaryButton,
              onTap: () {
                Navigator.of(context).push<void>(
                  MaterialPageRoute<void>(
                    builder: (_) => const TodaySummaryPage(),
                  ),
                );
              },
            ),
          ),
        ),
        Padding(
          padding: const EdgeInsets.fromLTRB(
            DsSpacing.shell,
            DsSpacing.xs,
            DsSpacing.shell,
            DsSpacing.sm,
          ),
          child: _CollapsibleHomeSearch(l10n: l10n, c: c),
        ),
        Expanded(
          child: Obx(() {
            if (c.loading.value) {
              if (!kIsWeb && c.eligibleForVideoFirstLoad) {
                return const KlingCalendarFullScreenVideoLoader();
              }
              return Center(
                child: TDCircleIndicator(
                  color: TDTheme.of(context).brandNormalColor,
                  size: 28,
                ),
              );
            }
            final list = c.sortedFilteredEvents;
            if (list.isEmpty) {
              final hasSearch = c.searchQuery.value.trim().isNotEmpty;
              final filtered = c.categoryFilter.value != null;
              return Center(
                child: Text(
                  hasSearch
                      ? l10n.emptySearchResults
                      : (filtered
                            ? l10n.emptyEventsFiltered
                            : l10n.emptyEvents),
                  textAlign: TextAlign.center,
                ),
              );
            }
            return _EventGrid(
              list: list,
              c: c,
              l10n: l10n,
              dateOrder: dateOrder,
              parseHex: parseHex,
              onOpenDetail: onOpenDetail,
              onConfirmDelete: onConfirmDelete,
            );
          }),
        ),
      ],
    );
  }
}

/// 默认收起，点击后展开完整搜索与快捷点选，给列表留出更多可视区域。
class _CollapsibleHomeSearch extends StatefulWidget {
  const _CollapsibleHomeSearch({required this.l10n, required this.c});

  final AppLocalizations l10n;
  final DaysMatterController c;

  @override
  State<_CollapsibleHomeSearch> createState() => _CollapsibleHomeSearchState();
}

class _CollapsibleHomeSearchState extends State<_CollapsibleHomeSearch> {
  bool _expanded = false;

  @override
  Widget build(BuildContext context) {
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final dur = reduceMotion ? Duration.zero : DsMotion.microInteraction;

    return AnimatedSize(
      duration: dur,
      alignment: Alignment.topCenter,
      curve: Curves.easeOutCubic,
      child: _expanded ? _buildExpanded(context) : _buildCollapsed(context),
    );
  }

  Widget _buildCollapsed(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final td = TDTheme.of(context);
    return MouseRegion(
      cursor: SystemMouseCursors.click,
      child: SizedBox(
        height: 48,
        child: Material(
          color: Colors.transparent,
          child: InkWell(
            borderRadius: BorderRadius.circular(12),
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _expanded = true);
            },
            child: Ink(
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(12),
                color: Color.alphaBlend(
                  scheme.surfaceContainerHighest.withValues(alpha: 0.42),
                  td.bgColorContainer,
                ),
                border: Border.all(
                  color: scheme.outlineVariant.withValues(alpha: 0.65),
                ),
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 12),
                child: Row(
                  children: [
                    Icon(
                      Icons.search_rounded,
                      color: scheme.onSurfaceVariant,
                      size: 22,
                    ),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        widget.l10n.dashboardSearchPanelOpen,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: Theme.of(context).textTheme.titleSmall?.copyWith(
                          fontWeight: FontWeight.w600,
                          color: scheme.onSurface,
                        ),
                      ),
                    ),
                    Obx(() {
                      final active = widget.c.searchQuery.value
                          .trim()
                          .isNotEmpty;
                      if (!active) return const SizedBox.shrink();
                      return Padding(
                        padding: const EdgeInsetsDirectional.only(start: 8),
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: scheme.primaryContainer,
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 8,
                              vertical: 3,
                            ),
                            child: Text(
                              widget.l10n.dashboardSearchActiveBadge,
                              style: Theme.of(context).textTheme.labelSmall
                                  ?.copyWith(
                                    fontWeight: FontWeight.w700,
                                    color: scheme.onPrimaryContainer,
                                  ),
                            ),
                          ),
                        ),
                      );
                    }),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildExpanded(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final tt = Theme.of(context).textTheme;
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                widget.l10n.dashboardSearchPanelOpen,
                style: tt.titleSmall?.copyWith(
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                ),
              ),
            ),
            IconButton(
              tooltip: widget.l10n.dashboardSearchPanelClose,
              onPressed: () {
                HapticFeedback.lightImpact();
                setState(() => _expanded = false);
              },
              icon: const Icon(Icons.expand_less_rounded),
            ),
          ],
        ),
        _HomeSearchSection(
          l10n: widget.l10n,
          c: widget.c,
          showIntroLine: false,
        ),
      ],
    );
  }
}

List<String> _uniqueQuickPickTitles(List<DayEvent> events, {int max = 12}) {
  final seen = <String>{};
  final out = <String>[];
  for (final e in events) {
    final raw = e.title.trim();
    if (raw.isEmpty) continue;
    final k = raw.toLowerCase();
    if (seen.contains(k)) continue;
    seen.add(k);
    out.add(raw);
    if (out.length >= max) break;
  }
  return out;
}

/// 快捷点选标题 + 可选关键字输入（单层描边，避免与输入框焦点描边叠加）。
class _HomeSearchSection extends StatefulWidget {
  const _HomeSearchSection({
    required this.l10n,
    required this.c,
    this.showIntroLine = true,
  });

  final AppLocalizations l10n;
  final DaysMatterController c;

  /// 为 `false` 时不展示说明小字（例如外层已有标题栏）。
  final bool showIntroLine;

  @override
  State<_HomeSearchSection> createState() => _HomeSearchSectionState();
}

class _HomeSearchSectionState extends State<_HomeSearchSection> {
  late final TextEditingController _controller;
  late final FocusNode _focus;

  @override
  void initState() {
    super.initState();
    _controller = TextEditingController(text: widget.c.searchQuery.value);
    _focus = FocusNode();
    _focus.addListener(_onFocusChanged);
    _controller.addListener(_onTextChanged);
  }

  void _onFocusChanged() {
    if (mounted) setState(() {});
  }

  void _onTextChanged() {
    final next = _controller.text;
    if (widget.c.searchQuery.value != next) {
      widget.c.searchQuery.value = next;
    }
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _focus.removeListener(_onFocusChanged);
    _controller.removeListener(_onTextChanged);
    _focus.dispose();
    _controller.dispose();
    super.dispose();
  }

  void _clear({bool requestFocusAfter = false}) {
    HapticFeedback.lightImpact();
    _controller.clear();
    widget.c.searchQuery.value = '';
    if (requestFocusAfter) {
      _focus.requestFocus();
    } else {
      _focus.unfocus();
    }
    if (mounted) setState(() {});
  }

  void _applyQuickTitle(String title) {
    HapticFeedback.selectionClick();
    _controller.text = title;
    widget.c.searchQuery.value = title;
    _focus.unfocus();
    if (mounted) setState(() {});
  }

  void _clearQuickToAll() {
    _clear(requestFocusAfter: false);
  }

  @override
  Widget build(BuildContext context) {
    final td = TDTheme.of(context);
    final scheme = Theme.of(context).colorScheme;
    final textTheme = Theme.of(context).textTheme;
    final focused = _focus.hasFocus;
    final hasText = _controller.text.trim().isNotEmpty;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final duration = reduceMotion ? Duration.zero : DsMotion.microInteraction;

    final fill = Color.alphaBlend(
      scheme.surfaceContainerHighest.withValues(alpha: 0.42),
      td.bgColorContainer,
    );
    final borderColor = focused
        ? scheme.primary
        : scheme.outlineVariant.withValues(alpha: 0.65);
    final iconColor = focused
        ? scheme.primary
        : scheme.onSurfaceVariant.withValues(alpha: 0.9);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (widget.showIntroLine) ...[
          Text(
            widget.l10n.dashboardQuickPickSectionHint,
            style: textTheme.bodySmall?.copyWith(
              color: scheme.onSurfaceVariant,
              height: 1.35,
            ),
          ),
          const SizedBox(height: 8),
        ] else ...[
          const SizedBox(height: 4),
        ],
        Obx(() {
          final titles = _uniqueQuickPickTitles(widget.c.sortedEvents);
          if (titles.isEmpty) {
            return const SizedBox.shrink();
          }
          final q = widget.c.searchQuery.value.trim();
          final qLower = q.toLowerCase();
          return SizedBox(
            height: 40,
            child: ListView.separated(
              scrollDirection: Axis.horizontal,
              padding: EdgeInsets.zero,
              itemCount: titles.length + 1,
              separatorBuilder: (_, _) => const SizedBox(width: 8),
              itemBuilder: (context, i) {
                if (i == 0) {
                  final allSelected = q.isEmpty;
                  return FilterChip(
                    label: Text(widget.l10n.dashboardQuickPickAll),
                    selected: allSelected,
                    showCheckmark: false,
                    visualDensity: VisualDensity.compact,
                    materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                    onSelected: (_) {
                      _clearQuickToAll();
                    },
                  );
                }
                final title = titles[i - 1];
                final selected =
                    qLower.isNotEmpty && qLower == title.toLowerCase();
                return FilterChip(
                  label: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 140),
                    child: Text(
                      title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                    ),
                  ),
                  selected: selected,
                  showCheckmark: false,
                  visualDensity: VisualDensity.compact,
                  materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
                  onSelected: (sel) {
                    if (!sel) {
                      _clearQuickToAll();
                      return;
                    }
                    _applyQuickTitle(title);
                  },
                );
              },
            ),
          );
        }),
        const SizedBox(height: 10),
        MouseRegion(
          cursor: SystemMouseCursors.text,
          child: GestureDetector(
            behavior: HitTestBehavior.translucent,
            onTap: () => _focus.requestFocus(),
            child: AnimatedContainer(
              duration: duration,
              curve: Curves.easeOutCubic,
              decoration: BoxDecoration(
                color: fill,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: borderColor, width: focused ? 2 : 1),
              ),
              padding: const EdgeInsetsDirectional.only(
                start: 10,
                end: 4,
                top: 2,
                bottom: 2,
              ),
              child: Row(
                children: [
                  Icon(Icons.search_rounded, size: 22, color: iconColor),
                  const SizedBox(width: 6),
                  Expanded(
                    child: Theme(
                      data: Theme.of(context).copyWith(
                        inputDecorationTheme: const InputDecorationTheme(
                          border: InputBorder.none,
                          enabledBorder: InputBorder.none,
                          focusedBorder: InputBorder.none,
                          disabledBorder: InputBorder.none,
                          errorBorder: InputBorder.none,
                          focusedErrorBorder: InputBorder.none,
                          filled: false,
                          isDense: true,
                          contentPadding: EdgeInsets.zero,
                        ),
                      ),
                      child: Semantics(
                        label: widget.l10n.dashboardSearchKeywordHint,
                        textField: true,
                        child: TextField(
                          controller: _controller,
                          focusNode: _focus,
                          textInputAction: TextInputAction.search,
                          keyboardType: TextInputType.text,
                          textCapitalization: TextCapitalization.sentences,
                          style: textTheme.bodyLarge?.copyWith(
                            color: scheme.onSurface,
                            fontWeight: FontWeight.w500,
                          ),
                          decoration: InputDecoration(
                            border: InputBorder.none,
                            enabledBorder: InputBorder.none,
                            focusedBorder: InputBorder.none,
                            disabledBorder: InputBorder.none,
                            errorBorder: InputBorder.none,
                            focusedErrorBorder: InputBorder.none,
                            filled: false,
                            isDense: true,
                            hintText: widget.l10n.dashboardSearchKeywordHint,
                            hintStyle: textTheme.bodyLarge?.copyWith(
                              color: scheme.onSurfaceVariant.withValues(
                                alpha: 0.72,
                              ),
                              fontWeight: FontWeight.w400,
                            ),
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 12,
                              horizontal: 2,
                            ),
                          ),
                          onSubmitted: (_) => _focus.unfocus(),
                          onTapOutside: (_) => _focus.unfocus(),
                        ),
                      ),
                    ),
                  ),
                  AnimatedSwitcher(
                    duration: duration,
                    switchInCurve: Curves.easeOut,
                    switchOutCurve: Curves.easeIn,
                    child: hasText
                        ? IconButton(
                            key: const ValueKey('clear'),
                            tooltip: widget.l10n.searchClearTooltip,
                            onPressed: () => _clear(requestFocusAfter: true),
                            icon: Icon(
                              Icons.close_rounded,
                              size: 20,
                              color: scheme.onSurfaceVariant,
                            ),
                            style: IconButton.styleFrom(
                              foregroundColor: scheme.onSurfaceVariant,
                              minimumSize: const Size(40, 40),
                              padding: EdgeInsets.zero,
                              tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                            ),
                          )
                        : const SizedBox(
                            key: ValueKey('empty'),
                            width: 8,
                            height: 40,
                          ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ],
    );
  }
}

class _EventGrid extends StatelessWidget {
  const _EventGrid({
    required this.list,
    required this.c,
    required this.l10n,
    required this.dateOrder,
    required this.parseHex,
    required this.onOpenDetail,
    required this.onConfirmDelete,
  });

  final List<DayEvent> list;
  final DaysMatterController c;
  final AppLocalizations l10n;
  final String dateOrder;
  final Color Function(String) parseHex;
  final void Function(DayEvent) onOpenDetail;
  final Future<void> Function(DayEvent) onConfirmDelete;

  @override
  Widget build(BuildContext context) {
    final width = MediaQuery.sizeOf(context).width;
    // Wide screen: 3 cols if content area > 900px, otherwise 2
    final crossCount = width > 900 ? 3 : 2;
    return GridView.builder(
      padding: const EdgeInsets.all(DsSpacing.shell),
      gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
        crossAxisCount: crossCount,
        crossAxisSpacing: 12,
        mainAxisSpacing: 12,
        childAspectRatio: 0.85,
      ),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final e = list[i];
        final colorHex = e.color ?? c.colorForCategory(e.category);
        final color = parseHex(colorHex);
        final label = dayDisplayLabelLocalized(e.date, e.type, l10n);
        final special = isSpecialDayLabel(e.date, e.type);
        final solar = DateTime.parse(e.date).toLocal();
        final solarLine = DateFormat(
          'yyyy-MM-dd EEEE',
          AppLocaleHolder.intlDateFormatLocale,
        ).format(solar);
        final lunarLine = lunarLabelForSolar(
          DateTime(solar.year, solar.month, solar.day),
        );
        final primary = dateOrder == UserPrefsService.dateOrderLunarFirst
            ? lunarLine
            : solarLine;
        final secondary = dateOrder == UserPrefsService.dateOrderLunarFirst
            ? solarLine
            : lunarLine;
        final pageBg = TDTheme.of(context).bgColorPage;

        return GestureDetector(
          onTap: () => onOpenDetail(e),
          onLongPress: () => onConfirmDelete(e),
          child: Card(
            clipBehavior: Clip.antiAlias,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Stack(
                  clipBehavior: Clip.none,
                  children: [
                    Container(
                      width: double.infinity,
                      color: color,
                      padding: const EdgeInsets.fromLTRB(30, 10, 30, 10),
                      alignment: Alignment.center,
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.center,
                        child: Text(
                          EventDisplayL10n.eventTitle(e, l10n),
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          softWrap: false,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: DsTypography.headlineMinor,
                            fontWeight: FontWeight.w800,
                            letterSpacing: 0.5,
                            height: 1.2,
                          ),
                        ),
                      ),
                    ),
                    Positioned(
                      left: 8,
                      top: 0,
                      bottom: 0,
                      child: Center(child: _dashboardTitleCalendarHole(pageBg)),
                    ),
                    Positioned(
                      right: 8,
                      top: 0,
                      bottom: 0,
                      child: Center(child: _dashboardTitleCalendarHole(pageBg)),
                    ),
                    if (DayEventImportance.isHardDeadline(e.importance))
                      Positioned(
                        right: 4,
                        top: 4,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 6,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: pageBg.withValues(alpha: 0.94),
                            borderRadius: BorderRadius.circular(6),
                            border: Border.all(
                              color: Theme.of(context).colorScheme.error,
                              width: 1.2,
                            ),
                          ),
                          child: Text(
                            l10n.eventFormHardDeadline,
                            style: TextStyle(
                              fontSize: 10,
                              fontWeight: FontWeight.w800,
                              color: Theme.of(context).colorScheme.error,
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
                Expanded(
                  child: Center(
                    child: _dashboardEventDayCount(context, label, special),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    vertical: 6,
                    horizontal: 4,
                  ),
                  decoration: BoxDecoration(
                    border: Border(
                      top: BorderSide(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                    ),
                  ),
                  child: Column(
                    children: [
                      Text(
                        primary,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: DsTypography.calendarCaption,
                          fontFamily: 'monospace',
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        secondary,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: DsTypography.sm,
                          fontWeight: FontWeight.w600,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

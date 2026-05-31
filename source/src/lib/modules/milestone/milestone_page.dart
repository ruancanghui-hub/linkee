import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/shared/ui/fd_nav_bar_back.dart';
import 'package:lianji/core/date/day_calculator.dart';
import 'package:lianji/core/locale/event_display_l10n.dart';
import 'package:lianji/core/models/event_category_def.dart';
import 'package:lianji/core/services/event_categories_service.dart';
import 'package:lianji/infra/repositories/models/day_event.dart';
import 'package:lianji/modules/event/event_detail_page.dart';
import 'package:lianji/modules/milestone/milestone_controller.dart';

/// 里程碑：以事件为视角，按与「今天」的距离分组（与纯日期 [DateCalculatorPage] 不同）
class MilestonePage extends StatelessWidget {
  const MilestonePage({super.key});

  @override
  Widget build(BuildContext context) {
    final svc = Modular.get<EventCategoriesService>();

    return FutureBuilder<void>(
      future: svc.ensureLoaded(),
      builder: (context, snap) {
        final td = TDTheme.of(context);
        if (snap.connectionState != ConnectionState.done) {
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
        final l10n = AppLocalizations.of(context);
        return Scaffold(
          backgroundColor: td.bgColorPage,
          appBar: TDNavBar(
            useDefaultBack: false,
            leftBarItems: fdNavBarBackItems(context),
            title: l10n.milestoneTitle,
            titleColor: td.textColorPrimary,
            backgroundColor: td.bgColorPage,
          ),
          body: GetBuilder<MilestoneController>(
            init: MilestoneController(Modular.get()),
            builder: (mc) {
              final c = mc.daysCtrl;
              if (c.loading.value) {
                return Center(
                  child: TDCircleIndicator(
                    color: td.brandNormalColor,
                    size: 28,
                  ),
                );
              }

              final sorted = c.sortedEvents;

              if (sorted.isEmpty) {
                return Center(
                  child: TDText(
                    l10n.milestoneEmpty,
                    font: td.fontBodyLarge,
                    textColor: td.textColorPlaceholder,
                  ),
                );
              }

              // Reactive: listen to events changes via Obx wrapping GetBuilder content
              return Obx(() {
                final bucketed = mc.bucketedEvents;
                final near = bucketed[MilestoneBucket.idxThisWeek];
                final mid = bucketed[MilestoneBucket.idxThisMonth];
                final far = <DayEvent>[
                  ...bucketed[MilestoneBucket.idxThisYear],
                  ...bucketed[MilestoneBucket.idxLater],
                ];

                return ListView(
                  padding: const EdgeInsets.all(16),
                  children: [
                    TDText(
                      l10n.milestoneSubtitle,
                      font: td.fontBodyMedium,
                      textColor: td.textColorPlaceholder,
                    ),
                    const SizedBox(height: 16),
                    _section(context, td, svc, l10n, l10n.milestoneSection7d, near),
                    _section(context, td, svc, l10n, l10n.milestoneSection30d, mid),
                    _section(context, td, svc, l10n, l10n.milestoneSectionFar, far),
                  ],
                );
              });
            },
          ),
        );
      },
    );
  }

  Widget _section(
    BuildContext context,
    TDThemeData td,
    EventCategoriesService svc,
    AppLocalizations l10n,
    String title,
    List<DayEvent> items,
  ) {
    if (items.isEmpty) return const SizedBox.shrink();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.only(bottom: 8, top: 8),
          child: TDText(
            title,
            font: td.fontTitleMedium,
            fontWeight: FontWeight.bold,
            textColor: td.textColorPrimary,
          ),
        ),
        ...items.map((e) => _tile(context, td, svc, l10n, e)),
      ],
    );
  }

  Widget _tile(
    BuildContext context,
    TDThemeData td,
    EventCategoriesService svc,
    AppLocalizations l10n,
    DayEvent e,
  ) {
    final dist = daysDistanceFromToday(e.date);
    final label = dayDisplayLabelLocalized(e.date, e.type, l10n);
    final cat = svc.byId(e.category);
    final iconName = cat?.iconName ?? DayEventCategory.fallbackIconName(e.category);
    final catName = EventDisplayL10n.categoryLabel(e.category, l10n, svc);
    final solar = DateTime.parse(e.date).toLocal();
    final dateLine = DateFormat('yyyy-MM-dd').format(solar);

    // Show badge when distance exactly hits a standard milestone (7, 30, 100, 365, …).
    final milestone = calculateMilestone(dist);
    final showMilestoneBadge = milestone == dist;

    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: TDCell(
        titleWidget: Row(
          children: [
            Icon(categoryIconDataFor(iconName), size: 28),
            const SizedBox(width: 8),
            Expanded(
              child: TDText(
                EventDisplayL10n.eventTitle(e, l10n),
                font: td.fontBodyLarge,
                textColor: td.textColorPrimary,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
            if (showMilestoneBadge) ...[
              const SizedBox(width: 4),
              Tooltip(
                message: milestoneReached(l10n, milestone, dist) ?? '',
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: td.brandNormalColor.withValues(alpha: 0.15),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.emoji_events,
                        size: 14,
                        color: td.brandNormalColor,
                      ),
                      const SizedBox(width: 2),
                      TDText(
                        _milestoneShortLabel(milestone),
                        font: td.fontBodySmall,
                        textColor: td.brandNormalColor,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ],
        ),
        description: l10n.milestoneCardDesc(catName, dateLine, dist.toString(), label),
        arrow: true,
        onClick: (_) {
          HapticFeedback.selectionClick();
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(
              builder: (_) => EventDetailPage(event: e),
            ),
          );
        },
      ),
    );
  }

  /// Maps a milestone value to a short display label.
  String _milestoneShortLabel(int milestone) {
    if (milestone >= 3650) return '${(milestone / 365).round()}y';
    if (milestone >= 1000) return '${milestone}d';
    if (milestone >= 365) return '1y';
    if (milestone >= 100) return '${milestone}d';
    return '${milestone}d';
  }
}

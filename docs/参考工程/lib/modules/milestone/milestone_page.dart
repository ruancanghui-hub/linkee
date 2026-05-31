import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:intl/intl.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/ui/fd_nav_bar_back.dart';
import 'package:till365/shared/ui/fd_empty_state.dart';
import 'package:till365/shared/ui/fd_error_state.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';
import 'package:till365/shared/ui/event_badges.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/models/event_category_def.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/modules/event/event_detail_page.dart';
import 'package:till365/modules/milestone/milestone_controller.dart';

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
            body: FdLoadingStateWidget.standard(),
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
              // Wrap all reactive content in Obx so we respond to DaysMatterController state changes
              // (loading, events). GetBuilder alone can't detect _daysCtrl changes since
              // MilestoneController has no reactive state of its own.
              return Obx(() {
                if (c.loading.value) {
                  return FdLoadingStateWidget.standard();
                }

                if (c.loadError.value != null) {
                  return FdErrorStateWidget.standard(
                    message: l10n.commonLoadFailed,
                    onRetry: () => c.retry(),
                    l10n: l10n,
                  );
                }

                final sorted = c.sortedEvents;

                if (sorted.isEmpty) {
                  return FdEmptyStateWidget.standard(
                    message: l10n.milestoneEmpty,
                    icon: Icons.flag_outlined,
                    l10n: l10n,
                  );
                }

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
                    _section(
                      context,
                      td,
                      svc,
                      l10n,
                      l10n.milestoneSection7d,
                      near,
                    ),
                    _section(
                      context,
                      td,
                      svc,
                      l10n,
                      l10n.milestoneSection30d,
                      mid,
                    ),
                    _section(
                      context,
                      td,
                      svc,
                      l10n,
                      l10n.milestoneSectionFar,
                      far,
                    ),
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
    final iconName =
        cat?.iconName ?? DayEventCategory.fallbackIconName(e.category);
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
              MilestoneBadge(
                milestone: milestone,
                l10n: l10n,
                color: td.brandNormalColor,
              ),
            ],
            if (DayEventImportance.isHardDeadline(e.importance)) ...[
              const SizedBox(width: 4),
              HardDeadlineBadge(
                l10n: l10n,
                borderColor: td.errorNormalColor,
                backgroundColor: td.bgColorContainer,
              ),
            ],
          ],
        ),
        description: l10n.milestoneCardDesc(
          catName,
          dateLine,
          dist.toString(),
          label,
        ),
        arrow: true,
        onClick: (_) {
          HapticFeedback.selectionClick();
          Navigator.of(context).push<void>(
            MaterialPageRoute<void>(builder: (_) => EventDetailPage(event: e)),
          );
        },
      ),
    );
  }
}

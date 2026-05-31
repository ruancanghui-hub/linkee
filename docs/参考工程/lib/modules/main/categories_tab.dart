import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:uuid/uuid.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/models/event_category_def.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/modules/days_matter/days_matter_controller.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:till365/shared/ui/app_tab_icons.dart';
import 'package:till365/shared/ui/fd_error_state.dart';
import 'package:till365/shared/ui/fd_loading_state.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 倒数本 Tab（首页第二 Tab，分类管理 + 工具入口）
class CategoriesTab extends StatefulWidget {
  const CategoriesTab({
    super.key,
    required this.c,
    required this.eventCategories,
    required this.onOpenCalculator,
    required this.onOpenMilestone,
    required this.onSelectCategory,
    required this.onCreateWithCategory,
  });

  final DaysMatterController c;
  final EventCategoriesService eventCategories;
  final Future<void> Function() onOpenCalculator;
  final Future<void> Function() onOpenMilestone;
  final void Function(String?) onSelectCategory;
  final Future<void> Function(String categoryKey) onCreateWithCategory;

  @override
  State<CategoriesTab> createState() => _CategoriesTabState();
}

class _CategoriesTabState extends State<CategoriesTab> {
  Future<void>? _ready;

  @override
  void initState() {
    super.initState();
    _startLoading();
  }

  Future<void> _startLoading() async {
    _ready = widget.eventCategories.ensureLoaded();
    if (mounted) setState(() {});
  }

  Future<void> _retry() async {
    await widget.eventCategories.ensureLoaded();
  }

  void _showPickCategoryForNewEvent(BuildContext context) {
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context);
    final cats = widget.eventCategories.categories;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (ctx) {
        return SafeArea(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              ListTile(
                title: Text(
                  l10n.onboardingHint,
                  style: TextStyle(
                    fontSize: DsTypography.bodyLg,
                    fontWeight: FontWeight.w700,
                    color: Theme.of(ctx).colorScheme.onSurface,
                  ),
                ),
              ),
              ...cats.map(
                (d) => ListTile(
                  minVerticalPadding: 12,
                  leading: Icon(
                    categoryIconDataFor(d.iconName),
                    size: DsTypography.headlineMinor,
                  ),
                  title: Text(
                    EventDisplayL10n.categoryLabel(
                      d.id,
                      l10n,
                      widget.eventCategories,
                    ),
                    style: const TextStyle(
                      fontSize: DsTypography.bodyLg,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  onTap: () async {
                    Navigator.pop(ctx);
                    await widget.onCreateWithCategory(d.id);
                  },
                ),
              ),
            ],
          ),
        );
      },
    );
  }

  Future<void> _showAddCategory(BuildContext context) async {
    HapticFeedback.selectionClick();
    final l10n = AppLocalizations.of(context);
    final nameCtrl = TextEditingController();
    final iconCtrl = TextEditingController(text: 'event');
    await showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.addCategoryTitle),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            TextField(
              controller: nameCtrl,
              decoration: InputDecoration(
                labelText: l10n.categoryNameLabel,
                border: const OutlineInputBorder(),
              ),
              autofocus: true,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: iconCtrl,
              decoration: InputDecoration(
                labelText: l10n.categoryIconLabel,
                hintText: 'event',
                border: const OutlineInputBorder(),
              ),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () async {
              final name = nameCtrl.text.trim();
              if (name.isEmpty) return;
              var iconName = iconCtrl.text.trim();
              if (iconName.isEmpty) iconName = 'event';
              final id = 'custom_${const Uuid().v4()}';
              await widget.eventCategories.addCustom(
                id: id,
                name: name,
                iconName: iconName,
              );
              if (ctx.mounted) Navigator.pop(ctx);
              if (mounted) setState(() {});
            },
            child: Text(l10n.commonAdd),
          ),
        ],
      ),
    );
  }

  Future<void> _confirmRemoveCategory(
    BuildContext context,
    EventCategoryDef def,
  ) async {
    final l10n = AppLocalizations.of(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(l10n.deleteCategoryTitle),
        content: Text(l10n.deleteCategoryBody(def.name)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx, false),
            child: Text(l10n.commonCancel),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(ctx, true),
            child: Text(l10n.commonDelete),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      await widget.eventCategories.removeIfCustom(def.id);
      setState(() {});
    }
  }

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<void>(
      future: _ready,
      builder: (context, snap) {
        if (snap.connectionState != ConnectionState.done) {
          return FdLoadingStateWidget.standard();
        }
        if (snap.hasError) {
          final l10n = AppLocalizations.of(context);
          return FdErrorStateWidget.standard(
            message: l10n.commonLoadFailed,
            onRetry: () => _retry(),
            l10n: l10n,
          );
        }
        final cats = widget.eventCategories.categories;
        return Obx(() {
          final l10n = AppLocalizations.of(context);
          final total = widget.c.events.length;
          final td = TDTheme.of(context);
          final cs = Theme.of(context).colorScheme;

          Widget sectionLabel(String text) {
            return Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 8),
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

          Widget fullBleedCard({required List<Widget> children}) {
            return Card(
              margin: EdgeInsets.zero,
              elevation: 0,
              color: cs.surfaceContainerLow,
              surfaceTintColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(12),
              ),
              clipBehavior: Clip.antiAlias,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: children,
              ),
            );
          }

          return ColoredBox(
            color: td.bgColorPage,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 8, 16, 28),
              physics: const AlwaysScrollableScrollPhysics(),
              children: [
                Padding(
                  padding: const EdgeInsets.only(left: 4, right: 4, bottom: 10),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.center,
                    children: [
                      Expanded(
                        child: Text(
                          l10n.filterByCategory,
                          style: TextStyle(
                            fontSize: DsTypography.h3,
                            fontWeight: FontWeight.w700,
                            color: cs.onSurface,
                          ),
                        ),
                      ),
                      IconButton(
                        tooltip: l10n.tooltipAddCategory,
                        onPressed: () => _showAddCategory(context),
                        icon: appTabIconAsset(
                          AppTabIcons.add,
                          cs.primary,
                          size: 40,
                        ),
                      ),
                    ],
                  ),
                ),
                sectionLabel(l10n.sectionCategoryShelf),
                SizedBox(
                  height: 168,
                  child: ListView.separated(
                    scrollDirection: Axis.horizontal,
                    padding: EdgeInsets.zero,
                    itemCount: 1 + cats.length,
                    separatorBuilder: (_, _) => const SizedBox(width: 12),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _fakeBookCard(context);
                      }
                      final d = cats[index - 1];
                      final count = widget.c.countForCategory(d.id);
                      return _categoryCard(
                        context,
                        EventDisplayL10n.categoryLabel(
                          d.id,
                          l10n,
                          widget.eventCategories,
                        ),
                        count,
                        d.iconName,
                        () {
                          HapticFeedback.selectionClick();
                          widget.onSelectCategory(d.id);
                        },
                      );
                    },
                  ),
                ),
                const SizedBox(height: 22),
                sectionLabel(l10n.sectionListFilter),
                fullBleedCard(
                  children: [
                    _allEventsRow(context, total),
                    ...cats.expand(
                      (d) => [
                        Divider(
                          height: 1,
                          thickness: 1,
                          indent: 68,
                          color: cs.outlineVariant.withValues(alpha: 0.55),
                        ),
                        _categoryRow(
                          context,
                          d,
                          widget.c.countForCategory(d.id),
                        ),
                      ],
                    ),
                  ],
                ),
                const SizedBox(height: 20),
                sectionLabel(l10n.sectionTools),
                Row(
                  children: [
                    Expanded(
                      child: _toolTile(
                        context,
                        Icons.calculate,
                        l10n.toolDateCalculator,
                        widget.onOpenCalculator,
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: _toolTile(
                        context,
                        Icons.emoji_events,
                        l10n.toolMilestone,
                        widget.onOpenMilestone,
                      ),
                    ),
                  ],
                ),
              ],
            ),
          );
        });
      },
    );
  }

  Widget _categoriesCountBadge(BuildContext context, int count) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Text(
        '$count',
        style: TextStyle(
          fontSize: DsTypography.body,
          fontWeight: FontWeight.w700,
          color: cs.onSurfaceVariant,
        ),
      ),
    );
  }

  Widget _allEventsRow(BuildContext context, int total) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      minVerticalPadding: 12,
      leading: CircleAvatar(
        backgroundColor: cs.primaryContainer,
        child: Icon(
          Icons.public_rounded,
          color: cs.onPrimaryContainer,
          size: 26,
        ),
      ),
      title: Text(
        l10n.allEvents,
        style: const TextStyle(
          fontSize: DsTypography.bodyLg,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _categoriesCountBadge(context, total),
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: cs.onSurfaceVariant,
            size: 26,
          ),
        ],
      ),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onSelectCategory(null);
      },
    );
  }

  Widget _categoryRow(BuildContext context, EventCategoryDef d, int count) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
      minVerticalPadding: 12,
      leading: CircleAvatar(
        backgroundColor: cs.surfaceContainerHighest,
        child: Icon(
          categoryIconDataFor(d.iconName),
          size: DsTypography.headlineMinor,
        ),
      ),
      title: Text(
        EventDisplayL10n.categoryLabel(d.id, l10n, widget.eventCategories),
        style: const TextStyle(
          fontSize: DsTypography.bodyLg,
          fontWeight: FontWeight.w600,
        ),
      ),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          _categoriesCountBadge(context, count),
          if (!d.isSystem && count == 0) ...[
            const SizedBox(width: 4),
            IconButton(
              constraints: const BoxConstraints(minWidth: 40, minHeight: 40),
              padding: EdgeInsets.zero,
              icon: Icon(Icons.delete_outline, color: cs.error, size: 22),
              tooltip: l10n.tooltipDeleteCategory,
              onPressed: () => _confirmRemoveCategory(context, d),
            ),
          ],
          const SizedBox(width: 4),
          Icon(
            Icons.chevron_right_rounded,
            color: cs.onSurfaceVariant,
            size: 26,
          ),
        ],
      ),
      onTap: () {
        HapticFeedback.selectionClick();
        widget.onSelectCategory(d.id);
      },
    );
  }

  Widget _fakeBookCard(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surface,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        onTap: () => _showPickCategoryForNewEvent(context),
        borderRadius: BorderRadius.circular(14),
        child: Container(
          width: 124,
          height: 168,
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: cs.outlineVariant.withValues(alpha: 0.8)),
          ),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              appTabIconAsset(AppTabIcons.add, cs.primary, size: 38),
              const SizedBox(height: 10),
              Text(
                l10n.newEvent,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: DsTypography.body,
                  fontWeight: FontWeight.w600,
                  color: cs.onSurface,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _categoryCard(
    BuildContext context,
    String name,
    int count,
    String iconName,
    VoidCallback onTap,
  ) {
    final l10n = AppLocalizations.of(context);
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(14),
        child: SizedBox(
          width: 124,
          height: 168,
          child: Padding(
            padding: const EdgeInsets.fromLTRB(12, 12, 12, 10),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: Center(
                    child: Icon(categoryIconDataFor(iconName), size: 40),
                  ),
                ),
                Text(
                  name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: DsTypography.body,
                    fontWeight: FontWeight.w700,
                    color: cs.onSurface,
                    height: 1.25,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  l10n.eventCount(count),
                  style: TextStyle(
                    fontSize: DsTypography.sm,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurfaceVariant,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _toolTile(
    BuildContext context,
    IconData icon,
    String label,
    Future<void> Function() onTap,
  ) {
    final cs = Theme.of(context).colorScheme;
    return Material(
      color: cs.surfaceContainerLow,
      borderRadius: BorderRadius.circular(14),
      elevation: 0,
      child: InkWell(
        borderRadius: BorderRadius.circular(14),
        onTap: () async {
          HapticFeedback.selectionClick();
          await onTap();
        },
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 10),
          child: Row(
            children: [
              Icon(icon, color: cs.primary, size: 22),
              const SizedBox(width: 8),
              Expanded(
                child: Text(
                  label,
                  maxLines: 1,
                  softWrap: false,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: DsTypography.sm,
                    fontWeight: FontWeight.w600,
                    color: cs.onSurface,
                    height: 1.2,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: cs.onSurfaceVariant,
                size: 18,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

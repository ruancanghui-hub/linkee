import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/date/lunar_helper.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/infra/repositories/day_events_repository.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/shared/utils/my_utils.dart';

const int _kExportDisplayLimit = 30;

/// 成功返回 `null`；无数据返回 `'empty'`；失败返回错误说明。
Future<String?> shareExportedEventsPng(BuildContext context) async {
  try {
    final repo = Modular.get<DayEventsRepository>();
    final list = await repo.list();
    if (list.isEmpty) {
      if (repo.lastErrorMessage != null && repo.lastErrorMessage!.isNotEmpty) {
        return repo.lastErrorMessage;
      }
      return 'empty';
    }
    final cats = Modular.get<EventCategoriesService>();
    await cats.ensureLoaded();
    if (!context.mounted) return null;
    final err = await Navigator.of(context, rootNavigator: true).push<String?>(
      PageRouteBuilder<String?>(
        opaque: false,
        barrierColor: Colors.transparent,
        pageBuilder: (ctx, animation, secondaryAnimation) {
          final l10n = AppLocalizations.of(ctx);
          return _EventExportCapturePage(
            events: list,
            labelFor: (id) => EventDisplayL10n.categoryLabel(id, l10n, cats),
            l10n: l10n,
          );
        },
      ),
    );
    return err;
  } catch (e) {
    return e.toString();
  }
}

class _EventExportCapturePage extends StatefulWidget {
  const _EventExportCapturePage({
    required this.events,
    required this.labelFor,
    required this.l10n,
  });

  final List<DayEvent> events;
  final String Function(String categoryId) labelFor;
  final AppLocalizations l10n;

  @override
  State<_EventExportCapturePage> createState() =>
      _EventExportCapturePageState();
}

class _EventExportCapturePageState extends State<_EventExportCapturePage> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _started = false;

  @override
  void initState() {
    super.initState();
    // 首帧时离屏 RepaintBoundary 往往尚未完成 layout，toImage 会抛错；
    // 连续两帧后再捕获，并校验 hasSize。
    WidgetsBinding.instance.addPostFrameCallback((_) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _captureAndShare();
      });
    });
  }

  void _popResult(String? msg) {
    if (!mounted) return;
    Navigator.of(context, rootNavigator: true).pop<String?>(msg);
  }

  Future<void> _captureAndShare() async {
    if (_started) return;
    _started = true;
    if (!mounted) return;
    try {
      await Future<void>.delayed(const Duration(milliseconds: 32));
      if (!mounted) return;

      final boundary =
          _boundaryKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      final l10n = widget.l10n;
      if (boundary == null || !boundary.hasSize || boundary.size.isEmpty) {
        _popResult(l10n.exportErrLayoutIncomplete);
        return;
      }
      final dpr = MediaQuery.devicePixelRatioOf(context);
      final size = MediaQuery.sizeOf(context);
      // iPad / Mac 分享弹窗需要锚点矩形，否则可能抛错或无法弹出（在首个 await 前读取，避免 async gap 后误用 context）
      final shareOrigin = Rect.fromLTWH(0, 0, size.width, size.height);

      final image = await boundary.toImage(pixelRatio: dpr.clamp(1.0, 3.0));
      final bd = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bd == null) {
        _popResult(l10n.exportErrEncodeFail);
        return;
      }
      final dir = await getTemporaryDirectory();
      final path =
          '${dir.path}/till365_events_${DateTime.now().millisecondsSinceEpoch}.png';
      await File(path).writeAsBytes(bd.buffer.asUint8List());

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(path, mimeType: 'image/png', name: l10n.exportShareFilename),
          ],
          text: l10n.exportShareText,
          sharePositionOrigin: shareOrigin,
        ),
      );
      _popResult(null);
    } catch (e, st) {
      MyUtils.log('EventExport: $e $st');
      _popResult(widget.l10n.exportFailWithError('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = widget.events.length;
    final sorted = List<DayEvent>.from(widget.events)
      ..sort(
        (a, b) => daysDistanceFromToday(
          a.date,
        ).compareTo(daysDistanceFromToday(b.date)),
      );
    final slice = sorted.take(_kExportDisplayLimit).toList();
    final exportedAt = DateTime.now();

    return Material(
      color: Colors.transparent,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          Positioned(
            left: -12000,
            top: 0,
            child: RepaintBoundary(
              key: _boundaryKey,
              child: _ExportImageBody(
                totalCount: total,
                events: slice,
                exportedAt: exportedAt,
                labelFor: widget.labelFor,
                l10n: widget.l10n,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

String _formatSolarLine(DateTime d) {
  return DateFormat(
    'yyyy-MM-dd EEEE',
    AppLocaleHolder.intlDateFormatLocale,
  ).format(d);
}

Color _accentColorForEvent(DayEvent ev) {
  final raw = ev.color;
  if (raw != null && raw.isNotEmpty) {
    try {
      var s = raw.replaceFirst('#', '');
      if (s.length == 6) s = 'FF$s';
      return Color(int.parse(s, radix: 16));
    } catch (_) {}
  }
  final h = DayEventCategory.fallbackColorHex(
    DayEventCategory.normalizeFromDb(ev.category),
  );
  var s = h.replaceFirst('#', '');
  if (s.length == 6) s = 'FF$s';
  return Color(int.parse(s, radix: 16));
}

String _exportDaySummary(DayEvent ev, AppLocalizations l10n) {
  final target = DateTime.parse(ev.date).toLocal();
  final today = DateTime.now();
  final t0 = DateTime(today.year, today.month, today.day);
  final t1 = DateTime(target.year, target.month, target.day);
  if (ev.type == DayEventType.countdown) {
    final diff = t1.difference(t0).inDays;
    if (diff == 0) return l10n.exportSummaryCdToday;
    if (diff < 0) return l10n.exportSummaryCdPast;
    return l10n.exportSummaryCdRemain(diff);
  }
  final diff = t0.difference(t1).inDays;
  final dayNum = diff + 1;
  if (diff == 0) return l10n.exportSummaryCuFirst;
  return l10n.exportSummaryCuNth(dayNum);
}

/// 导出图中央醒目天数（与首页卡片数字语义一致）。
Widget _exportDayHeroRow(DayEvent ev, AppLocalizations l10n, Color accent) {
  const italic = FontStyle.italic;
  final target = DateTime.parse(ev.date).toLocal();
  final today = DateTime.now();
  final t0 = DateTime(today.year, today.month, today.day);
  final t1 = DateTime(target.year, target.month, target.day);
  if (ev.type == DayEventType.countdown) {
    final diff = t1.difference(t0).inDays;
    if (diff == 0) {
      return Text(
        l10n.exportHeroToday,
        style: TextStyle(
          fontSize: 48,
          fontWeight: FontWeight.w900,
          fontStyle: italic,
          color: accent,
          height: 1.05,
        ),
      );
    }
    final numStr = diff < 0 ? '0' : '$diff';
    return Row(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.baseline,
      textBaseline: TextBaseline.alphabetic,
      children: [
        Text(
          numStr,
          style: TextStyle(
            fontSize: 54,
            fontWeight: FontWeight.w900,
            fontStyle: italic,
            color: accent,
            height: 1,
          ),
        ),
        const SizedBox(width: 6),
        Text(
          l10n.exportHeroUnitDay,
          style: TextStyle(
            fontSize: 30,
            fontWeight: FontWeight.w800,
            color: accent.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
  final diff = t0.difference(t1).inDays;
  final dayNum = diff + 1;
  if (diff == 0) {
    return Text(
      l10n.exportHeroFirstDay,
      style: TextStyle(
        fontSize: 48,
        fontWeight: FontWeight.w900,
        fontStyle: italic,
        color: accent,
        height: 1.05,
      ),
    );
  }
  return Row(
    mainAxisSize: MainAxisSize.min,
    crossAxisAlignment: CrossAxisAlignment.baseline,
    textBaseline: TextBaseline.alphabetic,
    children: [
      Text(
        l10n.exportCountupPrefix,
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w700,
          color: Colors.grey.shade700,
        ),
      ),
      const SizedBox(width: 6),
      Text(
        '$dayNum',
        style: TextStyle(
          fontSize: 54,
          fontWeight: FontWeight.w900,
          fontStyle: italic,
          color: accent,
          height: 1,
        ),
      ),
      const SizedBox(width: 4),
      Text(
        l10n.exportCountupSuffix,
        style: TextStyle(
          fontSize: 30,
          fontWeight: FontWeight.w800,
          color: accent.withValues(alpha: 0.9),
        ),
      ),
    ],
  );
}

class _ExportImageBody extends StatelessWidget {
  const _ExportImageBody({
    required this.totalCount,
    required this.events,
    required this.exportedAt,
    required this.labelFor,
    required this.l10n,
  });

  final int totalCount;
  final List<DayEvent> events;
  final DateTime exportedAt;
  final String Function(String categoryId) labelFor;
  final AppLocalizations l10n;

  @override
  Widget build(BuildContext context) {
    final truncated = totalCount > _kExportDisplayLimit;
    final exportedAtStr = DateFormat(
      'yyyy-MM-dd HH:mm · EEEE',
      AppLocaleHolder.intlDateFormatLocale,
    ).format(exportedAt);
    return Container(
      width: 1080,
      decoration: const BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color(0xFFFFF9F5), Colors.white],
        ),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 36, vertical: 44),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Container(
                width: 8,
                height: 44,
                decoration: BoxDecoration(
                  color: Colors.deepOrange.shade400,
                  borderRadius: BorderRadius.circular(4),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  l10n.appTitle,
                  style: const TextStyle(
                    fontSize: 40,
                    fontWeight: FontWeight.w900,
                    color: Color(0xFF1A1A1A),
                    letterSpacing: 0.5,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            l10n.exportListSubtitle,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.w600,
              color: Colors.grey.shade800,
            ),
          ),
          const SizedBox(height: 20),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: Colors.grey.shade200),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  l10n.exportTimeLabel,
                  style: TextStyle(
                    fontSize: 20,
                    color: Colors.grey.shade600,
                    fontWeight: FontWeight.w500,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  exportedAtStr,
                  style: const TextStyle(
                    fontSize: 26,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF333333),
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l10n.exportMetaTotalSorted(totalCount),
                  style: TextStyle(
                    fontSize: 20,
                    height: 1.35,
                    color: Colors.grey.shade700,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 28),
          ...events.asMap().entries.map((e) {
            final i = e.key + 1;
            final ev = e.value;
            final catLabel = labelFor(ev.category);
            final accent = _accentColorForEvent(ev);
            String solarLine = ev.date;
            String lunarLine = '';
            try {
              final solar = DateTime.parse(ev.date).toLocal();
              solarLine = _formatSolarLine(solar);
              lunarLine = lunarLabelForSolar(
                DateTime(solar.year, solar.month, solar.day),
              );
            } catch (_) {}
            final daySummary = _exportDaySummary(ev, l10n);
            final typeZh = ev.type == DayEventType.countdown
                ? l10n.exportTypeCountdownShort
                : l10n.exportTypeCountupShort;

            return Padding(
              padding: const EdgeInsets.only(bottom: 22),
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(22),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(18),
                  border: Border.all(color: Colors.grey.shade200),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.04),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ],
                ),
                // 离屏 Stack 下 Column 纵轴常为无界；stretch 的 Row 会触发子节点 hasSize 断言，用 IntrinsicHeight 先算出高度。
                child: IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Container(
                        width: 6,
                        decoration: BoxDecoration(
                          color: accent,
                          borderRadius: BorderRadius.circular(3),
                        ),
                      ),
                      const SizedBox(width: 18),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            Text(
                              '$i. ${EventDisplayL10n.eventTitle(ev, l10n)}',
                              style: const TextStyle(
                                fontSize: 28,
                                fontWeight: FontWeight.w800,
                                color: Color(0xFF1A1A1A),
                                height: 1.25,
                              ),
                            ),
                            const SizedBox(height: 14),
                            _exportDayHeroRow(ev, l10n, accent),
                            const SizedBox(height: 8),
                            Text(
                              daySummary,
                              style: TextStyle(
                                fontSize: 22,
                                fontWeight: FontWeight.w600,
                                color: Colors.grey.shade800,
                              ),
                            ),
                            const SizedBox(height: 14),
                            Text(
                              l10n.exportSolarLine(solarLine),
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.grey.shade800,
                                height: 1.35,
                              ),
                            ),
                            if (lunarLine.isNotEmpty) ...[
                              const SizedBox(height: 6),
                              Text(
                                l10n.exportLunarLine(lunarLine),
                                style: TextStyle(
                                  fontSize: 20,
                                  color: Colors.grey.shade700,
                                  height: 1.35,
                                ),
                              ),
                            ],
                            const SizedBox(height: 10),
                            Text(
                              l10n.exportTypeCategoryLine(typeZh, catLabel),
                              style: TextStyle(
                                fontSize: 20,
                                color: Colors.grey.shade600,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            );
          }),
          if (truncated) ...[
            const SizedBox(height: 8),
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(16),
              decoration: BoxDecoration(
                color: Colors.amber.shade50,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: Colors.amber.shade200),
              ),
              child: Text(
                l10n.exportTruncatedNote(totalCount, _kExportDisplayLimit),
                style: TextStyle(
                  fontSize: 20,
                  color: Colors.grey.shade800,
                  height: 1.35,
                ),
              ),
            ),
          ],
          const SizedBox(height: 24),
          Center(
            child: Text(
              l10n.exportFooterTagline,
              style: TextStyle(
                fontSize: 20,
                color: Colors.grey.shade500,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

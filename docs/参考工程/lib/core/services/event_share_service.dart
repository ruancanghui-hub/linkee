import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:intl/intl.dart';
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/core/locale/app_locale_holder.dart';
import 'package:till365/core/locale/event_display_l10n.dart';
import 'package:till365/core/services/event_categories_service.dart';
import 'package:till365/infra/repositories/models/day_event.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/utils/my_utils.dart';

/// 单事件 PNG + `.ics` 分享（默认不含备注；运行时生成）。
abstract final class EventShareService {
  static Future<String?> share(BuildContext context, DayEvent event) async {
    try {
      final l10n = AppLocalizations.of(context);
      if (kIsWeb) {
        final title = EventDisplayL10n.eventTitle(event, l10n);
        final summary = _daySummaryLine(event, l10n);
        await SharePlus.instance.share(
          ShareParams(
            text: '$title\n$summary\n\n${l10n.eventShareWebFallback}',
          ),
        );
        return null;
      }

      if (!context.mounted) return null;
      final cats = Modular.get<EventCategoriesService>();
      await cats.ensureLoaded();
      if (!context.mounted) return null;

      final err = await Navigator.of(context, rootNavigator: true)
          .push<String?>(
            PageRouteBuilder<String?>(
              opaque: false,
              barrierColor: Colors.transparent,
              pageBuilder: (ctx, animation, secondaryAnimation) {
                final l10nC = AppLocalizations.of(ctx);
                return _SingleEventCapturePage(
                  event: event,
                  l10n: l10nC,
                  categoryLabel: EventDisplayL10n.categoryLabel(
                    event.category,
                    l10nC,
                    cats,
                  ),
                );
              },
            ),
          );
      return err;
    } catch (e) {
      return e.toString();
    }
  }

  static String _daySummaryLine(DayEvent ev, AppLocalizations l10n) {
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

  static String buildSingleEventIcs(DayEvent event, AppLocalizations l10n) {
    final d = DateTime.parse(event.date).toLocal();
    final dateStr =
        '${d.year.toString().padLeft(4, '0')}${d.month.toString().padLeft(2, '0')}${d.day.toString().padLeft(2, '0')}';
    final uid = '${event.id}@till365';
    final title = _icsEscape(EventDisplayL10n.eventTitle(event, l10n));
    final buf = StringBuffer()
      ..writeln('BEGIN:VCALENDAR')
      ..writeln('VERSION:2.0')
      ..writeln('PRODID:-//Till365//EN')
      ..writeln('BEGIN:VEVENT')
      ..writeln('UID:$uid')
      ..writeln('DTSTART;VALUE=DATE:$dateStr')
      ..writeln('SUMMARY:$title')
      ..writeln('END:VEVENT')
      ..writeln('END:VCALENDAR');
    return buf.toString();
  }

  static String _icsEscape(String s) {
    return s
        .replaceAll('\\', '\\\\')
        .replaceAll(',', '\\,')
        .replaceAll(';', '\\;')
        .replaceAll('\r', '')
        .replaceAll('\n', '\\n');
  }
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

class _SingleEventCapturePage extends StatefulWidget {
  const _SingleEventCapturePage({
    required this.event,
    required this.l10n,
    required this.categoryLabel,
  });

  final DayEvent event;
  final AppLocalizations l10n;
  final String categoryLabel;

  @override
  State<_SingleEventCapturePage> createState() =>
      _SingleEventCapturePageState();
}

class _SingleEventCapturePageState extends State<_SingleEventCapturePage> {
  final GlobalKey _boundaryKey = GlobalKey();
  bool _started = false;

  @override
  void initState() {
    super.initState();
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
      final shareOrigin = Rect.fromLTWH(0, 0, size.width, size.height);

      final image = await boundary.toImage(pixelRatio: dpr.clamp(1.0, 3.0));
      final bd = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bd == null) {
        _popResult(l10n.exportErrEncodeFail);
        return;
      }
      final dir = await getTemporaryDirectory();
      final stamp = DateTime.now().millisecondsSinceEpoch;
      final pngPath = '${dir.path}/till365_event_$stamp.png';
      await File(pngPath).writeAsBytes(bd.buffer.asUint8List());

      final icsBody = EventShareService.buildSingleEventIcs(widget.event, l10n);
      final icsPath = '${dir.path}/till365_event_$stamp.ics';
      await File(icsPath).writeAsString(icsBody);

      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile(
              pngPath,
              mimeType: 'image/png',
              name: l10n.eventShareFilename,
            ),
            XFile(
              icsPath,
              mimeType: 'text/calendar',
              name: l10n.eventShareIcsFilename,
            ),
          ],
          text: l10n.eventShareText,
          sharePositionOrigin: shareOrigin,
        ),
      );
      _popResult(null);
    } catch (e, st) {
      MyUtils.log('EventShareService: $e $st');
      _popResult(widget.l10n.exportFailWithError('$e'));
    }
  }

  @override
  Widget build(BuildContext context) {
    final ev = widget.event;
    final l10n = widget.l10n;
    final accent = _accentColorForEvent(ev);
    final solar = DateTime.parse(ev.date).toLocal();
    final solarLine = DateFormat(
      'yyyy-MM-dd EEEE',
      AppLocaleHolder.intlDateFormatLocale,
    ).format(solar);
    final summary = EventShareService._daySummaryLine(ev, l10n);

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
              child: Container(
                width: 360,
                color: const Color(0xFF1a1a1e),
                padding: const EdgeInsets.fromLTRB(24, 28, 24, 28),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Text(
                      '365 Till',
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.65),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                        letterSpacing: 1.2,
                      ),
                    ),
                    const SizedBox(height: 14),
                    Text(
                      EventDisplayL10n.eventTitle(ev, l10n),
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 22,
                        fontWeight: FontWeight.w800,
                        height: 1.25,
                      ),
                    ),
                    const SizedBox(height: 8),
                    Text(
                      l10n.exportTypeCategoryLine(
                        ev.type == DayEventType.countdown
                            ? l10n.exportTypeCountdownShort
                            : l10n.exportTypeCountupShort,
                        widget.categoryLabel,
                      ),
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.75),
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 20),
                    _ShareHeroRow(event: ev, l10n: l10n, accent: accent),
                    const SizedBox(height: 20),
                    Text(
                      solarLine,
                      style: TextStyle(
                        color: Colors.white.withValues(alpha: 0.85),
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      summary,
                      style: TextStyle(
                        color: accent.withValues(alpha: 0.95),
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _ShareHeroRow extends StatelessWidget {
  const _ShareHeroRow({
    required this.event,
    required this.l10n,
    required this.accent,
  });

  final DayEvent event;
  final AppLocalizations l10n;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    const italic = FontStyle.italic;
    final target = DateTime.parse(event.date).toLocal();
    final today = DateTime.now();
    final t0 = DateTime(today.year, today.month, today.day);
    final t1 = DateTime(target.year, target.month, target.day);
    if (event.type == DayEventType.countdown) {
      final diff = t1.difference(t0).inDays;
      if (diff == 0) {
        return Text(
          l10n.exportHeroToday,
          style: TextStyle(
            fontSize: 44,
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
              fontSize: 50,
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
              fontSize: 26,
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
          fontSize: 44,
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
            fontWeight: FontWeight.w800,
            color: accent.withValues(alpha: 0.9),
          ),
        ),
        Text(
          '$dayNum',
          style: TextStyle(
            fontSize: 50,
            fontWeight: FontWeight.w900,
            fontStyle: italic,
            color: accent,
            height: 1,
          ),
        ),
        Text(
          l10n.exportCountupSuffix,
          style: TextStyle(
            fontSize: 28,
            fontWeight: FontWeight.w800,
            color: accent.withValues(alpha: 0.9),
          ),
        ),
      ],
    );
  }
}

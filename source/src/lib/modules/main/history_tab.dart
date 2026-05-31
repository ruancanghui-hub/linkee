import 'package:flutter/material.dart';
import 'package:flutter_modular/flutter_modular.dart' as fm;
import 'package:intl/intl.dart';
import 'package:lianji/core/date/lunar_helper.dart';
import 'package:lianji/core/locale/app_locale_holder.dart';
import 'package:lianji/core/services/history_of_today_service.dart';
import 'package:lianji/l10n/gen/app_localizations.dart';
import 'package:lianji/shared/theme/design_tokens.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 历史上的今天 Tab（首页第三 Tab）
class HistoryTab extends StatefulWidget {
  const HistoryTab({super.key});

  @override
  State<HistoryTab> createState() => _HistoryTabState();
}

class _HistoryTabState extends State<HistoryTab> {
  bool _loading = true;
  HistoryOfTodayFetchResult? _result;

  List<HistoricalEventItem> get _items => _result?.items ?? const [];

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load({bool ignoreCache = false}) async {
    if (!ignoreCache) {
      setState(() => _loading = true);
    }
    final r = await fm.Modular.get<HistoryOfTodayService>().fetch(
      ignoreCache: ignoreCache,
    );
    if (mounted) {
      setState(() {
        _result = r;
        _loading = false;
      });
    }
  }

  Future<void> _onRefresh() => _load(ignoreCache: true);

  String _attributionLine(AppLocalizations l10n, HistoryOfTodayFetchResult r) {
    if (r.items.isEmpty) return '';
    final parts = <String>[];
    if (r.usedFallback) {
      parts.add(l10n.historySampleData);
    } else {
      if (r.includesWikimedia) {
        parts.add(l10n.historyWikimedia);
      }
      if (r.includesGeminiSupplement) {
        parts.add(l10n.historySupabaseAi);
      }
    }
    return parts.join(' · ');
  }

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context);
    final now = DateTime.now();
    final intlLoc = AppLocaleHolder.intlDateFormatLocale;
    final y = DateFormat('yyyy', intlLoc).format(now);
    final m = DateFormat('MM', intlLoc).format(now);
    final d = DateFormat('dd', intlLoc).format(now);
    final lunarToday = lunarLabelForSolar(
      DateTime(now.year, now.month, now.day),
    );

    if (_loading) {
      return Center(
        child: TDCircleIndicator(
          color: TDTheme.of(context).brandNormalColor,
          size: 28,
        ),
      );
    }

    return RefreshIndicator(
      onRefresh: _onRefresh,
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(16),
        children: [
          Container(
            padding: const EdgeInsets.all(24),
            decoration: BoxDecoration(
              color: Theme.of(context).colorScheme.surfaceContainerHigh,
              borderRadius: BorderRadius.circular(32),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _dateBox(context, y),
                const Text('-', style: TextStyle(fontWeight: FontWeight.bold)),
                _dateBox(context, m),
                const Text('-', style: TextStyle(fontWeight: FontWeight.bold)),
                _dateBox(context, d),
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            l10n.historyIdaily,
            textAlign: TextAlign.center,
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(24),
            child: AspectRatio(
              aspectRatio: 16 / 9,
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Container(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          Theme.of(context).colorScheme.primary,
                          Theme.of(context).colorScheme.tertiary,
                        ],
                      ),
                    ),
                    child: Center(
                      child: Icon(
                        Icons.history_rounded,
                        size: 64,
                        color: Colors.white.withValues(alpha: 0.85),
                      ),
                    ),
                  ),
                  Positioned(
                    left: 0,
                    right: 0,
                    bottom: 0,
                    child: Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        gradient: LinearGradient(
                          begin: Alignment.bottomCenter,
                          end: Alignment.topCenter,
                          colors: [
                            Colors.black.withValues(alpha: 0.6),
                            Colors.transparent,
                          ],
                        ),
                      ),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            DateFormat('MMMM d, yyyy', intlLoc).format(now),
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: DsTypography.caption,
                            ),
                          ),
                          Text(
                            l10n.historyExploreTagline,
                            style: const TextStyle(color: Colors.white, fontSize: DsTypography.sm),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Text(
                        l10n.historyHoliday,
                        style: const TextStyle(
                          fontSize: DsTypography.bodyLg,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Flexible(
                        child: Text(
                          lunarToday,
                          style: TextStyle(
                            color: Theme.of(context).colorScheme.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 16),
                  Text(
                    l10n.historyEvents,
                    style: const TextStyle(fontSize: DsTypography.bodyLg, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 12),
                  ..._items.map(
                    (e) => Padding(
                      padding: const EdgeInsets.only(bottom: 12),
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          SizedBox(
                            width: 48,
                            child: Text(
                              e.year,
                              style: TextStyle(
                                fontWeight: FontWeight.bold,
                                color: Theme.of(context).colorScheme.primary,
                              ),
                            ),
                          ),
                          Expanded(
                            child: Text(
                              e.event,
                              style: const TextStyle(fontSize: DsTypography.sm),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                  if (_items.isEmpty)
                    Padding(
                      padding: const EdgeInsets.only(top: 8),
                      child: Text(
                        l10n.historyEmpty,
                        style: TextStyle(
                          fontSize: DsTypography.sm,
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ),
                  if (_result != null && _attributionLine(l10n, _result!).isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      _attributionLine(l10n, _result!),
                      style: TextStyle(
                        fontSize: DsTypography.micro,
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _dateBox(BuildContext context, String v) {
    final cs = Theme.of(context).colorScheme;
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 4),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: cs.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: cs.outline.withValues(alpha: 0.5)),
      ),
      child: Text(
        v,
        style: TextStyle(
          fontSize: DsTypography.headlineMinor,
          fontWeight: FontWeight.bold,
          fontFamily: 'monospace',
          color: cs.onSurface,
        ),
      ),
    );
  }
}

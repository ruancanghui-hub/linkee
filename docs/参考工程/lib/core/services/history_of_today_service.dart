import 'dart:convert';

import 'package:dio/dio.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:till365/core/config/env_config.dart';
import 'package:till365/shared/utils/my_utils.dart';
import 'package:till365/shared/utils/sp_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HistoricalEventItem {
  HistoricalEventItem({required this.year, required this.event});

  final String year;
  final String event;

  factory HistoricalEventItem.fromJson(Map<String, dynamic> json) {
    return HistoricalEventItem(
      year: json['year']?.toString() ?? '',
      event: json['event']?.toString() ?? '',
    );
  }

  Map<String, dynamic> toJson() => {'year': year, 'event': event};
}

/// [fetch] 的元数据，用于 UI 署名与空态说明
class HistoryOfTodayFetchResult {
  const HistoryOfTodayFetchResult({
    required this.items,
    this.includesWikimedia = false,
    this.includesGeminiSupplement = false,
    this.usedFallback = false,
    this.errorMessage,
  });

  final List<HistoricalEventItem> items;
  final bool includesWikimedia;
  final bool includesGeminiSupplement;
  final bool usedFallback;

  /// 网络错误说明（仅当 fetch 全部失败且 fallback 也为空时）
  final String? errorMessage;
}

/// 混合数据源：维基媒体 onthisday 为主，本地缓存与 asset 兜底，可选合并 Supabase Gemini Edge Function。
///
/// [dio] 参数允许注入 mock Dio（用于测试），为空时使用真实 HTTP 客户端。
class HistoryOfTodayService {
  HistoryOfTodayService({Dio? dio}) : _dio = dio ?? _createDio();

  final Dio _dio;

  static const String _fallbackAssetPath =
      'assets/history/on_this_day_fallback.json';
  static const String _cacheKeyPrefix = 'history_otd_v1_';
  static const int _ttlMs = 24 * 60 * 60 * 1000;

  /// 在已配置 Supabase 时是否请求 `history_of_today` 并与维基结果合并去重
  static const bool mergeGeminiWhenSupabaseConfigured = true;

  static Dio _createDio() {
    return Dio(
      BaseOptions(
        connectTimeout: const Duration(milliseconds: 12000),
        receiveTimeout: const Duration(milliseconds: 12000),
        headers: <String, dynamic>{
          'Accept': 'application/json',
          'User-Agent': 'Till365/1.0 (Flutter; historical events; open source)',
        },
      ),
    );
  }

  String _mmdd(DateTime d) =>
      '${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';

  String _cachePayloadKey(String mmdd) => '$_cacheKeyPrefix$mmdd';

  HistoryOfTodayFetchResult? _readCache(String mmdd) {
    final raw = SpUtils.getString(_cachePayloadKey(mmdd), defValue: '');
    if (raw == null || raw.isEmpty) return null;
    try {
      final map = jsonDecode(raw) as Map<String, dynamic>;
      final ts = (map['ts'] as num?)?.toInt() ?? 0;
      if (DateTime.now().millisecondsSinceEpoch - ts > _ttlMs) return null;
      final list = map['items'] as List<dynamic>?;
      if (list == null) return null;
      final items = list
          .map(
            (e) => HistoricalEventItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
      return HistoryOfTodayFetchResult(
        items: items,
        includesWikimedia: map['includesWikimedia'] as bool? ?? false,
        includesGeminiSupplement:
            map['includesGeminiSupplement'] as bool? ?? false,
        usedFallback: map['usedFallback'] as bool? ?? false,
      );
    } catch (e, st) {
      MyUtils.log('HistoryOfTodayService._readCache: $e $st');
      return null;
    }
  }

  Future<void> _writeCache(String mmdd, HistoryOfTodayFetchResult r) async {
    if (r.items.isEmpty) return;
    final map = <String, dynamic>{
      'ts': DateTime.now().millisecondsSinceEpoch,
      'items': r.items.map((e) => e.toJson()).toList(),
      'includesWikimedia': r.includesWikimedia,
      'includesGeminiSupplement': r.includesGeminiSupplement,
      'usedFallback': r.usedFallback,
    };
    await SpUtils.putString(_cachePayloadKey(mmdd), jsonEncode(map));
  }

  /// [lang]：`zh` 中文维基，`en` 英文维基（API 结构相同）。
  Future<List<HistoricalEventItem>> _fetchWikimedia(
    DateTime d, {
    String lang = 'zh',
  }) async {
    final url =
        'https://api.wikimedia.org/feed/v1/wikipedia/$lang/onthisday/events/${d.month}/${d.day}';
    final res = await _dio.get<Map<String, dynamic>>(url);
    final data = res.data;
    if (data == null) return [];
    final events = data['events'] as List<dynamic>?;
    if (events == null) return [];
    final out = <HistoricalEventItem>[];
    for (final e in events) {
      if (e is! Map) continue;
      final m = Map<String, dynamic>.from(e);
      final text = m['text']?.toString() ?? '';
      if (text.isEmpty) continue;
      final year = m['year'];
      out.add(
        HistoricalEventItem(
          year: year == null ? '' : year.toString(),
          event: text,
        ),
      );
    }
    return out;
  }

  Future<List<HistoricalEventItem>> _fetchGeminiEdge(DateTime d) async {
    if (!EnvConfig.hasSupabaseConfig) return [];
    try {
      final res = await Supabase.instance.client.functions.invoke(
        'history_of_today',
        body: <String, dynamic>{'month': d.month, 'day': d.day},
      );
      final data = res.data;
      // ignore: dead_code — data is dynamic; analyzer false-positive due to offline package resolution
      if (data is! String) return [];
      final decoded = jsonDecode(data) as List<dynamic>;
      return decoded
          .map(
            (e) => HistoricalEventItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (e, st) {
      MyUtils.log('HistoryOfTodayService._fetchGeminiEdge: $e $st');
      return [];
    }
  }

  Map<String, dynamic>? _fallbackMap;

  Future<List<HistoricalEventItem>> _loadFallback(String mmdd) async {
    try {
      _fallbackMap ??=
          jsonDecode(await rootBundle.loadString(_fallbackAssetPath))
              as Map<String, dynamic>;
      final raw = _fallbackMap![mmdd];
      if (raw is! List) return [];
      return raw
          .map(
            (e) => HistoricalEventItem.fromJson(
              Map<String, dynamic>.from(e as Map),
            ),
          )
          .toList();
    } catch (e, st) {
      MyUtils.log('HistoryOfTodayService._loadFallback: $e $st');
      return [];
    }
  }

  String _dedupeKey(HistoricalEventItem e) {
    final y = e.year.trim();
    final t = e.event.trim().toLowerCase();
    return '$y|$t';
  }

  List<HistoricalEventItem> _mergeDedupe(
    List<HistoricalEventItem> primary,
    List<HistoricalEventItem> secondary,
  ) {
    final seen = <String>{};
    final out = <HistoricalEventItem>[];
    for (final e in primary) {
      final k = _dedupeKey(e);
      if (seen.add(k)) out.add(e);
    }
    for (final e in secondary) {
      final k = _dedupeKey(e);
      if (seen.add(k)) out.add(e);
    }
    return out;
  }

  /// [ignoreCache] 为 true 时跳过读缓存，但仍会在成功拉取后写回缓存。
  Future<HistoryOfTodayFetchResult> fetch({
    DateTime? date,
    bool ignoreCache = false,
  }) async {
    final d = date ?? DateTime.now();
    final mmdd = _mmdd(d);
    await SpUtils.getInstance();

    if (!ignoreCache) {
      final hit = _readCache(mmdd);
      if (hit != null) return hit;
    }

    var wikiZhFailed = false;
    var wikiEnFailed = false;
    var wiki = <HistoricalEventItem>[];
    try {
      wiki = await _fetchWikimedia(d, lang: 'zh');
    } catch (e, st) {
      wikiZhFailed = true;
      MyUtils.log('HistoryOfTodayService.fetch wiki zh: $e $st');
    }
    // 中文无数据或请求失败时再试英文（仍属维基媒体 onthisday，便于网络或地域差异时兜底）
    if (wiki.isEmpty) {
      try {
        wiki = await _fetchWikimedia(d, lang: 'en');
        if (wiki.isNotEmpty) {
          MyUtils.log(
            'HistoryOfTodayService.fetch: using en.wikipedia onthisday',
          );
        }
      } catch (e, st) {
        wikiEnFailed = true;
        MyUtils.log('HistoryOfTodayService.fetch wiki en: $e $st');
      }
    }

    var gemini = <HistoricalEventItem>[];
    if (EnvConfig.hasSupabaseConfig && mergeGeminiWhenSupabaseConfigured) {
      gemini = await _fetchGeminiEdge(d);
    }

    final merged = _mergeDedupe(wiki, gemini);

    if (merged.isEmpty) {
      final fb = await _loadFallback(mmdd);
      if (fb.isNotEmpty) {
        await _writeCache(
          mmdd,
          HistoryOfTodayFetchResult(
            items: fb,
            includesWikimedia: false,
            includesGeminiSupplement: false,
            usedFallback: true,
          ),
        );
        return HistoryOfTodayFetchResult(
          items: fb,
          includesWikimedia: false,
          includesGeminiSupplement: false,
          usedFallback: true,
        );
      }
      // All sources failed — surface error to UI
      final errParts = <String>[];
      if (wikiZhFailed) errParts.add('zh');
      if (wikiEnFailed) errParts.add('en');
      final errMsg = errParts.isNotEmpty
          ? 'WikiFetchFailed:${errParts.join(',')}'
          : 'AllSourcesEmpty';
      return HistoryOfTodayFetchResult(
        items: const [],
        errorMessage: errMsg,
      );
    }

    final result = HistoryOfTodayFetchResult(
      items: merged,
      includesWikimedia: wiki.isNotEmpty,
      includesGeminiSupplement: gemini.isNotEmpty,
      usedFallback: false,
    );

    await _writeCache(mmdd, result);

    return result;
  }
}

// ---------------------------------------------------------------------------
// Test subclass — placed in the same library so it can override private
// methods. Used by tests to inject fake network responses.
// ---------------------------------------------------------------------------

/// Mock subclass of [HistoryOfTodayService] that intercepts [_fetchWikimedia]
/// and [_fetchGeminiEdge] to return controlled data without hitting the network.
///
/// Override [mockZhEvents] / [mockEnEvents] to control what the zh/en endpoints
/// return. Set [mockZhThrow] / [mockEnThrow] to simulate network failures.
class MockHistoryOfTodayService extends HistoryOfTodayService {
  MockHistoryOfTodayService({
    super.dio,
    List<HistoricalEventItem>? mockZhEvents,
    List<HistoricalEventItem>? mockEnEvents,
    bool mockZhThrow = false,
    bool mockEnThrow = false,
    List<HistoricalEventItem>? mockGeminiEvents,
    /// When true, [_fetchGeminiEdge] returns [mockGeminiEvents] even if
    /// [EnvConfig.hasSupabaseConfig] is false (normally gemini is skipped).
    bool forceGemini = false,
    /// When true, [_loadFallback] returns [mockFallbackEvents]. Null = use real asset.
    List<HistoricalEventItem>? mockFallbackEvents,
    /// When true, bypasses the [EnvConfig.hasSupabaseConfig] check on the
    /// gemini merge branch so [_fetchGeminiEdge] is called in tests.
    bool forceMergeGemini = false,
  })  : _mockZhEvents = mockZhEvents,
        _mockEnEvents = mockEnEvents,
        _mockZhThrow = mockZhThrow,
        _mockEnThrow = mockEnThrow,
        _mockGeminiEvents = mockGeminiEvents,
        _forceGemini = forceGemini,
        _mockFallbackEvents = mockFallbackEvents,
        _forceMergeGemini = forceMergeGemini;

  final List<HistoricalEventItem>? _mockZhEvents;
  final List<HistoricalEventItem>? _mockEnEvents;
  final bool _mockZhThrow;
  final bool _mockEnThrow;
  final List<HistoricalEventItem>? _mockGeminiEvents;
  final bool _forceGemini;
  final List<HistoricalEventItem>? _mockFallbackEvents;
  final bool _forceMergeGemini;

  @override
  Future<List<HistoricalEventItem>> _fetchWikimedia(
    DateTime d, {
    String lang = 'zh',
  }) async {
    if (lang == 'zh') {
      if (_mockZhThrow) throw Exception('Fake zh network failure');
      return _mockZhEvents ??
          [
            HistoricalEventItem(
                year: '2020', event: 'COVID-19 pandemic declared'),
            HistoricalEventItem(
                year: '1969', event: 'Apollo 11 lands on Moon'),
          ];
    } else {
      if (_mockEnThrow) throw Exception('Fake en network failure');
      return _mockEnEvents ??
          [
            HistoricalEventItem(
                year: '2020', event: 'COVID-19 pandemic declared (en)'),
            HistoricalEventItem(
                year: '1969', event: 'Apollo 11 lands on Moon (en)'),
          ];
    }
  }

  @override
  Future<List<HistoricalEventItem>> _fetchGeminiEdge(DateTime d) async {
    if (_forceGemini || EnvConfig.hasSupabaseConfig) {
      return _mockGeminiEvents ?? [];
    }
    return [];
  }

  @override
  Future<List<HistoricalEventItem>> _loadFallback(String mmdd) async {
    // Null means "use real asset"; [] (or any value) means "use this mock data"
    if (_mockFallbackEvents == null) {
      return super._loadFallback(mmdd);
    }
    return _mockFallbackEvents;
  }

  /// Overrides [fetch] to replace the gemini merge condition with
  /// [_forceMergeGemini] so tests can exercise the gemini code path without
  /// a real Supabase config.
  @override
  Future<HistoryOfTodayFetchResult> fetch({
    DateTime? date,
    bool ignoreCache = false,
  }) async {
    final d = date ?? DateTime.now();
    final mmdd = _mmdd(d);
    await SpUtils.getInstance();

    if (!ignoreCache) {
      final hit = _readCache(mmdd);
      if (hit != null) return hit;
    }

    var wikiZhFailed = false;
    var wikiEnFailed = false;
    var wiki = <HistoricalEventItem>[];
    try {
      wiki = await _fetchWikimedia(d, lang: 'zh');
    } catch (e, st) {
      wikiZhFailed = true;
      MyUtils.log('HistoryOfTodayService.fetch wiki zh: $e $st');
    }
    if (wiki.isEmpty) {
      try {
        wiki = await _fetchWikimedia(d, lang: 'en');
        if (wiki.isNotEmpty) {
          MyUtils.log(
            'HistoryOfTodayService.fetch: using en.wikipedia onthisday',
          );
        }
      } catch (e, st) {
        wikiEnFailed = true;
        MyUtils.log('HistoryOfTodayService.fetch wiki en: $e $st');
      }
    }

    // Use _forceMergeGemini (test flag) instead of EnvConfig.hasSupabaseConfig
    var gemini = <HistoricalEventItem>[];
    if (_forceMergeGemini && HistoryOfTodayService.mergeGeminiWhenSupabaseConfigured) {
      gemini = await _fetchGeminiEdge(d);
    }

    final merged = _mergeDedupe(wiki, gemini);

    if (merged.isEmpty) {
      final fb = await _loadFallback(mmdd);
      if (fb.isNotEmpty) {
        await _writeCache(
          mmdd,
          HistoryOfTodayFetchResult(
            items: fb,
            includesWikimedia: false,
            includesGeminiSupplement: false,
            usedFallback: true,
          ),
        );
        return HistoryOfTodayFetchResult(
          items: fb,
          includesWikimedia: false,
          includesGeminiSupplement: false,
          usedFallback: true,
        );
      }
      final errParts = <String>[];
      if (wikiZhFailed) errParts.add('zh');
      if (wikiEnFailed) errParts.add('en');
      final errMsg = errParts.isNotEmpty
          ? 'WikiFetchFailed:${errParts.join(',')}'
          : 'AllSourcesEmpty';
      return HistoryOfTodayFetchResult(
        items: const [],
        errorMessage: errMsg,
      );
    }

    final result = HistoryOfTodayFetchResult(
      items: merged,
      includesWikimedia: wiki.isNotEmpty,
      includesGeminiSupplement: gemini.isNotEmpty,
      usedFallback: false,
    );

    await _writeCache(mmdd, result);

    return result;
  }
}

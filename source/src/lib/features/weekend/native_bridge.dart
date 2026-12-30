import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Share Extension 与 WidgetKit 共用 App Group。读取队列不会删除任何条目。
abstract final class WeekendNative {
  static const _channel = MethodChannel('com.nightelf.lianji/share');
  static bool get _available =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.iOS;

  static Future<List<Map<String, String>>> pending() async {
    if (!_available) return const [];
    final items = await _channel.invokeListMethod<Object?>('weekendPending');
    return [
      for (final item in items ?? const [])
        Map<String, String>.from(item as Map),
    ];
  }

  /// 仅在记录已落盘（或重复的原链已定位）后调用，失败时保留记录供重试。
  static Future<void> ack(String id) async {
    if (_available) await _channel.invokeMethod<void>('weekendAck', id);
  }

  static Future<bool> takeWidgetTap() async {
    if (!_available) return false;
    return await _channel.invokeMethod<bool>('takeWidgetTap') ?? false;
  }

  static bool get supportsWidget => _available;

  static Future<bool?> widgetInstalled() async {
    if (!_available) return null;
    try {
      return await _channel
          .invokeMethod<bool>('weekendWidgetInstalled')
          .timeout(const Duration(seconds: 4), onTimeout: () => null);
    } on PlatformException {
      return null;
    } on MissingPluginException {
      return null;
    }
  }

  static Future<void> refreshWidget() async {
    if (_available) await _channel.invokeMethod<void>('weekendWidgetRefresh');
  }

  /// 卡片和依据的计数相互独立。原链只用于分享去重，不会写入组件快照。
  static Future<void> sync({
    required int pending,
    required int remaining,
    required Iterable<String> urls,
    Iterable<String> confirmedIDs = const [],
    int? total,
    int candidates = 0,
    bool showCover = false,
    String? coverPath,
    String? title,
  }) async {
    if (!_available) return;
    await _channel.invokeMethod<void>('weekendSync', {
      'pending': pending,
      'remaining': remaining,
      'total': total ?? remaining,
      'candidates': candidates,
      'urls': urls.where((url) => url.isNotEmpty).toList(),
      if (confirmedIDs.isNotEmpty) 'confirmedIDs': confirmedIDs.toList(),
      if (showCover && coverPath != null) 'coverPath': coverPath,
    });
  }
}

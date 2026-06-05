import 'package:flutter/foundation.dart';

/// 收藏家养成事件（本地 debug 埋点，后续可接分析 SDK）
class CollectorTelemetry {
  CollectorTelemetry._();

  static void track(String event, [Map<String, Object?> props = const {}]) {
    if (!kDebugMode) return;
    final buf = StringBuffer('[CollectorTelemetry] $event');
    if (props.isNotEmpty) {
      buf.write(' ${props.entries.map((e) => '${e.key}=${e.value}').join(' ')}');
    }
    debugPrint(buf.toString());
  }
}

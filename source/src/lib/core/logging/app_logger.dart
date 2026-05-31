import 'package:flutter/foundation.dart';
import 'package:talker_flutter/talker_flutter.dart';

/// Release 构建使用静默 Talker，避免调试日志进入生产包行为（若接入 Talker UI 可再区分）。
class AppLogger {
  static final Talker talker = kDebugMode ? TalkerFlutter.init() : Talker();
}

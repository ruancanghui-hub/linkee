import 'package:flutter/material.dart';

/// 硬截止 7/3/1 节奏写入 `reminderJson`（与现有提醒字段并存；由 [NotificationService] 解析 `rhythmFires`）。
abstract final class DeadlineRhythmTemplate {
  static const rhythmTemplateId = 'deadline_7_3_1';

  static const List<int> _offsetsDays = [7, 3, 1, 0];

  static List<Map<String, dynamic>> buildFires(TimeOfDay defaultTime) {
    return _offsetsDays
        .map(
          (o) => <String, dynamic>{
            'offsetDays': o,
            'hour': defaultTime.hour,
            'minute': defaultTime.minute,
          },
        )
        .toList(growable: false);
  }

  /// 合并进完整 `reminderJson` 的片段（不含 `enabled` / `type` / `time` / `advanceDays`）。
  static Map<String, dynamic> buildReminderPatch({
    required TimeOfDay defaultTime,
  }) {
    return <String, dynamic>{
      'rhythmTemplateId': rhythmTemplateId,
      'rhythmFires': buildFires(defaultTime),
    };
  }
}

import 'package:flutter/material.dart';
import 'package:till365/shared/theme/design_tokens.dart';

/// 详情页元信息行：左标签右数值，便于扫读（对齐表单卡片信息密度）。
///
/// 使用场景：事件详情页的日期、农历、模式等元信息展示。
///
/// ```dart
/// FdMetaLine(
///   label: '目标日期',
///   value: '2025-01-01',
///   cs: colorScheme,
/// ),
/// FdMetaLine(
///   label: '农历',
///   value: '腊月初八',
///   cs: colorScheme,
///   muted: true, // 次要信息用 muted 样式
/// ),
/// ```
class FdMetaLine extends StatelessWidget {
  const FdMetaLine({
    super.key,
    required this.label,
    required this.value,
    required this.colorScheme,
    this.muted = false,
  });

  /// 左侧标签文本
  final String label;

  /// 右侧数值文本
  final String value;

  /// ColorScheme，通常从 BuildContext 取得
  final ColorScheme colorScheme;

  /// 为 true 时使用淡色样式（FontWeight.w400 + onSurfaceVariant）
  final bool muted;

  @override
  Widget build(BuildContext context) {
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SizedBox(
          width: 52,
          child: Text(
            label,
            style: TextStyle(
              fontSize: DsTypography.sm,
              color: colorScheme.onSurfaceVariant,
            ),
          ),
        ),
        Expanded(
          child: Text(
            value,
            textAlign: TextAlign.end,
            style: TextStyle(
              fontSize: DsTypography.body,
              fontWeight: muted ? FontWeight.w400 : FontWeight.w500,
              color: muted
                  ? colorScheme.onSurfaceVariant
                  : colorScheme.onSurface,
            ),
          ),
        ),
      ],
    );
  }
}

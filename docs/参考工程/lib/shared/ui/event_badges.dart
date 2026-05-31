import 'package:flutter/material.dart';
import 'package:till365/core/date/day_calculator.dart';
import 'package:till365/l10n/gen/app_localizations.dart';

/// 里程碑徽章：显示 trophy 图标 + 短标签（如 "100d"、"1y"）。
///
/// 紧凑样式用于列表项中的内嵌徽章，与里程碑页面和事件详情页保持一致。
class MilestoneBadge extends StatelessWidget {
  const MilestoneBadge({
    super.key,
    required this.milestone,
    required this.l10n,
    this.iconSize = 14,
    this.fontSize = 12,
    required this.color,
  });

  /// 里程碑天数（如 7、30、100、365）
  final int milestone;

  final AppLocalizations l10n;

  /// 主题色，用于图标和文字颜色
  final Color color;

  /// 图标大小，默认 14
  final double iconSize;

  /// 字体大小，默认 12
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: l10n.milestoneReached(milestoneShortLabel(milestone)),
      child: Container(
        padding: const EdgeInsets.symmetric(
          horizontal: 6,
          vertical: 2,
        ),
        decoration: BoxDecoration(
          color: color.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              Icons.emoji_events,
              size: iconSize,
              color: color,
            ),
            const SizedBox(width: 2),
            Text(
              milestoneShortLabel(milestone),
              style: TextStyle(
                fontSize: fontSize,
                fontWeight: FontWeight.w600,
                color: color,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// 硬截止徽章：红色边框标签，表示事件为硬截止日期。
///
/// 紧凑样式用于列表项中的内嵌徽章，与里程碑页面和首页保持一致。
class HardDeadlineBadge extends StatelessWidget {
  const HardDeadlineBadge({
    super.key,
    required this.l10n,
    this.borderColor,
    this.backgroundColor,
    this.fontSize = 10,
  });

  final AppLocalizations l10n;

  /// 边框颜色，默认使用 error 颜色
  final Color? borderColor;

  /// 背景颜色，默认透明
  final Color? backgroundColor;

  /// 字体大小，默认 10
  final double fontSize;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final errorColor = borderColor ?? theme.colorScheme.error;
    final bgColor = backgroundColor ?? theme.colorScheme.surfaceContainerLow;

    return Container(
      padding: const EdgeInsets.symmetric(
        horizontal: 6,
        vertical: 2,
      ),
      decoration: BoxDecoration(
        color: bgColor.withValues(alpha: 0.94),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(
          color: errorColor,
          width: 1.2,
        ),
      ),
      child: Text(
        l10n.eventFormHardDeadline,
        style: TextStyle(
          fontSize: fontSize,
          fontWeight: FontWeight.w800,
          color: errorColor,
        ),
      ),
    );
  }
}

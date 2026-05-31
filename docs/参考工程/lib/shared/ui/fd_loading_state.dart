import 'package:flutter/material.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

import 'package:till365/shared/theme/design_tokens.dart';

/// 通用的加载状态组件，显示加载动画和可选消息。
///
/// [message] - 可选的加载消息
/// [iconSize] - 动画图标大小，默认 32
/// [padding] - 内边距，默认 32
/// [iconColor] - 加载图标颜色，默认使用主题占位符颜色
class FdLoadingStateWidget extends StatelessWidget {
  const FdLoadingStateWidget({
    super.key,
    this.message,
    this.iconSize = 32,
    this.padding = 32,
    this.iconColor,
  });

  final String? message;
  final double iconSize;
  final double padding;
  final Color? iconColor;

  /// 标准加载状态（图标32，内边距32）
  factory FdLoadingStateWidget.standard({
    Key? key,
    String? message,
    double iconSize = 32,
    double padding = 32,
    Color? iconColor,
  }) {
    return FdLoadingStateWidget(
      key: key,
      message: message,
      iconSize: iconSize,
      padding: padding,
      iconColor: iconColor,
    );
  }

  /// 紧凑加载状态（图标24，内边距16）
  factory FdLoadingStateWidget.compact({
    Key? key,
    String? message,
    double iconSize = 24,
    double padding = 16,
    Color? iconColor,
  }) {
    return FdLoadingStateWidget(
      key: key,
      message: message,
      iconSize: iconSize,
      padding: padding,
      iconColor: iconColor,
    );
  }

  /// 小型加载状态（图标20，内边距8），适用于导航栏等紧凑场景
  factory FdLoadingStateWidget.small({
    Key? key,
    String? message,
    double iconSize = 20,
    double padding = 8,
    Color? iconColor,
  }) {
    return FdLoadingStateWidget(
      key: key,
      message: message,
      iconSize: iconSize,
      padding: padding,
      iconColor: iconColor,
    );
  }

  @override
  Widget build(BuildContext context) {
    final td = TDTheme.of(context);
    return Center(
      child: Padding(
        padding: EdgeInsets.all(padding),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            SizedBox(
              width: iconSize,
              height: iconSize,
              child: TDCircleIndicator(
                size: iconSize,
                color: iconColor ?? td.textColorPlaceholder.withValues(alpha: 0.6),
              ),
            ),
            if (message != null) ...[
              const SizedBox(height: 16),
              Text(
                message!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: DsTypography.bodyLg,
                  color: td.textColorSecondary,
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

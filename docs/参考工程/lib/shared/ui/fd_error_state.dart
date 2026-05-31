import 'package:flutter/material.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 通用的错误状态组件，显示加载失败图标、错误消息和重试按钮。
///
/// [message] - 主错误消息（必填）
/// [secondaryMessage] - 可选的次要说明文字
/// [iconSize] - 图标大小，默认 56
/// [padding] - 内边距，默认 32
/// [onRetry] - 重试回调（必填）
/// [l10n] - 本地化字符串（必填）
class FdErrorStateWidget extends StatelessWidget {
  const FdErrorStateWidget({
    super.key,
    required this.message,
    this.secondaryMessage,
    this.iconSize = 56,
    this.padding = 32,
    required this.onRetry,
    required this.l10n,
  });

  final String message;
  final String? secondaryMessage;
  final double iconSize;
  final double padding;
  final VoidCallback onRetry;
  final AppLocalizations l10n;

  /// 标准错误状态（图标56，内边距32）
  factory FdErrorStateWidget.standard({
    Key? key,
    required String message,
    String? secondaryMessage,
    required VoidCallback onRetry,
    required AppLocalizations l10n,
  }) {
    return FdErrorStateWidget(
      key: key,
      message: message,
      secondaryMessage: secondaryMessage,
      iconSize: 56,
      padding: 32,
      onRetry: onRetry,
      l10n: l10n,
    );
  }

  /// 紧凑错误状态（图标48，内边距16）
  factory FdErrorStateWidget.compact({
    Key? key,
    required String message,
    String? secondaryMessage,
    required VoidCallback onRetry,
    required AppLocalizations l10n,
  }) {
    return FdErrorStateWidget(
      key: key,
      message: message,
      secondaryMessage: secondaryMessage,
      iconSize: 48,
      padding: 16,
      onRetry: onRetry,
      l10n: l10n,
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
            Icon(
              Icons.cloud_off_rounded,
              size: iconSize,
              color: td.errorNormalColor.withValues(alpha: 0.7),
            ),
            const SizedBox(height: 16),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: DsTypography.bodyLg,
                color: td.textColorSecondary,
              ),
            ),
            if (secondaryMessage != null) ...[
              const SizedBox(height: 8),
              Text(
                secondaryMessage!,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: DsTypography.sm,
                  color: td.textColorSecondary,
                ),
              ),
            ],
            const SizedBox(height: 24),
            TDButton(
              text: l10n.commonRetry,
              theme: TDButtonTheme.primary,
              onTap: onRetry,
            ),
          ],
        ),
      ),
    );
  }
}

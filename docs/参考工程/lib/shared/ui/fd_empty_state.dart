import 'package:flutter/material.dart';
import 'package:till365/l10n/gen/app_localizations.dart';
import 'package:till365/shared/theme/design_tokens.dart';
import 'package:tdesign_flutter/tdesign_flutter.dart';

/// 通用的空状态组件，显示空状态图标、消息和可选操作按钮。
///
/// [message] - 主空状态消息（必填）
/// [secondaryMessage] - 可选的次要说明文字
/// [icon] - 图标（默认 Icons.inbox_outlined）
/// [iconSize] - 图标大小，默认 56
/// [padding] - 内边距，默认 32
/// [actionLabel] - 可选操作按钮文本（如"创建事件"）
/// [onAction] - 操作按钮回调（需要 actionLabel）
/// [l10n] - 本地化字符串（可选，仅用于需要本地化按钮等场景）
class FdEmptyStateWidget extends StatelessWidget {
  const FdEmptyStateWidget({
    super.key,
    required this.message,
    this.secondaryMessage,
    this.icon,
    this.iconSize = 56,
    this.padding = 32,
    this.actionLabel,
    this.onAction,
    this.l10n,
  });

  final String message;
  final String? secondaryMessage;
  final IconData? icon;
  final double iconSize;
  final double padding;
  final String? actionLabel;
  final VoidCallback? onAction;
  final AppLocalizations? l10n;

  /// 标准空状态（图标56，内边距32）
  factory FdEmptyStateWidget.standard({
    Key? key,
    required String message,
    String? secondaryMessage,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    AppLocalizations? l10n,
  }) {
    return FdEmptyStateWidget(
      key: key,
      message: message,
      secondaryMessage: secondaryMessage,
      icon: icon,
      iconSize: 56,
      padding: 32,
      actionLabel: actionLabel,
      onAction: onAction,
      l10n: l10n,
    );
  }

  /// 紧凑空状态（图标48，内边距16）
  factory FdEmptyStateWidget.compact({
    Key? key,
    required String message,
    String? secondaryMessage,
    IconData? icon,
    String? actionLabel,
    VoidCallback? onAction,
    AppLocalizations? l10n,
  }) {
    return FdEmptyStateWidget(
      key: key,
      message: message,
      secondaryMessage: secondaryMessage,
      icon: icon,
      iconSize: 48,
      padding: 16,
      actionLabel: actionLabel,
      onAction: onAction,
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
              icon ?? Icons.inbox_outlined,
              size: iconSize,
              color: td.textColorPlaceholder.withValues(alpha: 0.6),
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
            if (actionLabel != null && onAction != null) ...[
              const SizedBox(height: 24),
              TDButton(
                text: actionLabel!,
                theme: TDButtonTheme.primary,
                onTap: onAction,
              ),
            ],
          ],
        ),
      ),
    );
  }
}

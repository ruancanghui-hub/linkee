import 'package:flutter/material.dart';
import 'package:till365/shared/theme/design_tokens.dart';

/// 权限/引导类对话框：顶区图标 + 标题 + 说明 + 主次按钮（对齐 FD 紫系、易扫读）。
class PermissionPromptDialog extends StatelessWidget {
  const PermissionPromptDialog({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    required this.actions,
  });

  final IconData icon;
  final String title;
  final String message;
  final List<PermissionPromptActionData<dynamic>> actions;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    return Dialog(
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(DsRadius.xl),
      ),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 24, 22, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Center(
              child: Container(
                width: 56,
                height: 56,
                decoration: BoxDecoration(
                  color: cs.primaryContainer.withValues(alpha: 0.45),
                  shape: BoxShape.circle,
                ),
                child: Icon(icon, size: 28, color: cs.primary),
              ),
            ),
            const SizedBox(height: 18),
            Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: DsTypography.h3,
                fontWeight: FontWeight.w700,
                color: cs.onSurface,
                height: 1.25,
              ),
            ),
            const SizedBox(height: 10),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: DsTypography.body,
                height: 1.45,
                color: cs.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 22),
            for (var i = 0; i < actions.length; i++) ...[
              if (i > 0) const SizedBox(height: 8),
              _ActionTile(data: actions[i]),
            ],
          ],
        ),
      ),
    );
  }
}

class PermissionPromptActionData<T> {
  const PermissionPromptActionData({
    required this.label,
    required this.value,
    this.style = PermissionPromptActionStyle.primary,
  });

  final String label;
  final T? value;
  final PermissionPromptActionStyle style;
}

enum PermissionPromptActionStyle { primary, secondary, text }

class _ActionTile extends StatelessWidget {
  const _ActionTile({required this.data});

  final PermissionPromptActionData<dynamic> data;

  @override
  Widget build(BuildContext context) {
    final cs = Theme.of(context).colorScheme;
    void tap() => Navigator.of(context).pop(data.value);

    switch (data.style) {
      case PermissionPromptActionStyle.primary:
        return FilledButton(
          onPressed: tap,
          style: FilledButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DsRadius.lg),
            ),
          ),
          child: Text(data.label),
        );
      case PermissionPromptActionStyle.secondary:
        return OutlinedButton(
          onPressed: tap,
          style: OutlinedButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 14),
            foregroundColor: cs.onSurface,
            side: BorderSide(color: cs.outline.withValues(alpha: 0.6)),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(DsRadius.lg),
            ),
          ),
          child: Text(data.label),
        );
      case PermissionPromptActionStyle.text:
        return TextButton(
          onPressed: tap,
          style: TextButton.styleFrom(
            padding: const EdgeInsets.symmetric(vertical: 12),
          ),
          child: Text(data.label),
        );
    }
  }
}

Future<T?> showPermissionPromptDialog<T>({
  required BuildContext context,
  required IconData icon,
  required String title,
  required String message,
  required List<PermissionPromptActionData<T>> actions,
  bool barrierDismissible = false,
}) {
  return showDialog<T>(
    context: context,
    barrierDismissible: barrierDismissible,
    builder: (ctx) => PermissionPromptDialog(
      icon: icon,
      title: title,
      message: message,
      actions: actions,
    ),
  );
}

import 'package:flutter/material.dart';

import '../../core/services/cache_clear_service.dart';
import '../theme/lianji_tokens.dart';
import 'lianji_pressable.dart';

/// 展示清理缓存确认弹窗；用户确认后返回清理结果，取消则 null
Future<CacheClearResult?> showLianjiCacheClearDialog(
  BuildContext context, {
  required CacheStats stats,
  required Future<CacheClearResult> Function() onConfirmClear,
}) {
  return showDialog<CacheClearResult>(
    context: context,
    barrierDismissible: true,
    builder: (ctx) => _CacheClearDialog(
      stats: stats,
      onConfirmClear: onConfirmClear,
    ),
  );
}

class _CacheClearDialog extends StatefulWidget {
  const _CacheClearDialog({
    required this.stats,
    required this.onConfirmClear,
  });

  final CacheStats stats;
  final Future<CacheClearResult> Function() onConfirmClear;

  @override
  State<_CacheClearDialog> createState() => _CacheClearDialogState();
}

class _CacheClearDialogState extends State<_CacheClearDialog> {
  var _clearing = false;

  Future<void> _confirm() async {
    setState(() => _clearing = true);
    try {
      final result = await widget.onConfirmClear();
      if (mounted) Navigator.of(context).pop(result);
    } finally {
      if (mounted) setState(() => _clearing = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final total = CacheClearService.formatBytes(widget.stats.totalBytes);
    final image = CacheClearService.formatBytes(widget.stats.imageCacheBytes);
    final temp = CacheClearService.formatBytes(widget.stats.tempBytes);
    final app = CacheClearService.formatBytes(widget.stats.appCacheBytes);

    return AlertDialog(
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      title: const Text(
        '清理缓存',
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w800,
          color: LianjiTokens.ink,
        ),
      ),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            widget.stats.isEmpty
                ? '当前没有可清理的缓存文件。'
                : '将释放约 $total 空间',
            style: TextStyle(
              fontSize: 15,
              height: 1.45,
              color: LianjiTokens.ink.withValues(alpha: 0.88),
            ),
          ),
          if (!widget.stats.isEmpty) ...[
            const SizedBox(height: 14),
            _BreakdownRow(label: '图片内存缓存', value: image),
            _BreakdownRow(label: '临时文件', value: temp),
            if (widget.stats.appCacheBytes > 0)
              _BreakdownRow(label: '应用缓存目录', value: app),
          ],
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: LianjiTokens.pinkSoft,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Text(
              '不会删除你的碎片、链路、学习记录与签到数据。',
              style: TextStyle(
                fontSize: 13,
                height: 1.4,
                fontWeight: FontWeight.w600,
                color: LianjiTokens.pinkDeep,
              ),
            ),
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: _clearing ? null : () => Navigator.of(context).pop(false),
          child: Text('取消', style: TextStyle(color: LianjiTokens.muted)),
        ),
        LianjiPressable(
          onTap: _clearing ? null : _confirm,
          borderRadius: 12,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
            child: _clearing
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                      strokeWidth: 2,
                      color: LianjiTokens.pinkDeep,
                    ),
                  )
                : const Text(
                    '确认清理',
                    style: TextStyle(
                      color: LianjiTokens.pinkDeep,
                      fontWeight: FontWeight.w700,
                      fontSize: 16,
                    ),
                  ),
          ),
        ),
      ],
    );
  }
}

class _BreakdownRow extends StatelessWidget {
  const _BreakdownRow({required this.label, required this.value});

  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Row(
        children: [
          Expanded(
            child: Text(
              label,
              style: TextStyle(fontSize: 14, color: LianjiTokens.muted),
            ),
          ),
          Text(
            value,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w600,
              color: LianjiTokens.ink,
            ),
          ),
        ],
      ),
    );
  }
}

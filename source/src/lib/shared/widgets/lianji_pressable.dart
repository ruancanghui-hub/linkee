import 'package:flutter/material.dart';

/// 对齐 HTML button.is-pressed 按压反馈
class LianjiPressable extends StatefulWidget {
  const LianjiPressable({
    super.key,
    required this.child,
    this.onTap,
    this.borderRadius = 12,
  });

  final Widget child;
  final VoidCallback? onTap;

  /// 853 设计稿圆角
  final double borderRadius;

  @override
  State<LianjiPressable> createState() => _LianjiPressableState();
}

class _LianjiPressableState extends State<LianjiPressable> {
  bool _pressed = false;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (_) => setState(() => _pressed = true),
      onTapUp: (_) => setState(() => _pressed = false),
      onTapCancel: () => setState(() => _pressed = false),
      onTap: widget.onTap,
      child: AnimatedScale(
        scale: _pressed ? 0.99 : 1,
        duration: const Duration(milliseconds: 140),
        child: widget.child,
      ),
    );
  }
}

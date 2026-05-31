import 'package:flutter/material.dart';
import 'package:hugeicons/hugeicons.dart';

import 'lianji_icon_map.dart';

class LianjiHugeIcon extends StatelessWidget {
  const LianjiHugeIcon(
    this.name, {
    super.key,
    this.size = 22,
    this.color,
    this.strokeWidth,
  });

  /// HTML data-hgi 键名
  final String name;

  /// 853 设计稿像素
  final double size;
  final Color? color;
  final double? strokeWidth;

  @override
  Widget build(BuildContext context) {
    final icon = lianjiHugeIconData(name) ?? lianjiHugeIconFallback();
    final scaledSize = size;
    return HugeIcon(
      icon: icon,
      size: scaledSize,
      color: color,
      strokeWidth: strokeWidth,
    );
  }
}

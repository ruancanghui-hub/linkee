/// 链路封面颜色枚举
/// 用于标识不同链路的视觉区分
enum ChainColor {
  pink,
  purple,
  blue,
  green,
  orange,
  yellow;

  /// 渐变起始色（HEX）
  String get gradientStart {
    switch (this) {
      case ChainColor.pink:
        return '#FFB6C1';
      case ChainColor.purple:
        return '#DDA0DD';
      case ChainColor.blue:
        return '#87CEEB';
      case ChainColor.green:
        return '#98FB98';
      case ChainColor.orange:
        return '#FFA500';
      case ChainColor.yellow:
        return '#FFD700';
    }
  }

  /// 渐变结束色（HEX）
  String get gradientEnd {
    switch (this) {
      case ChainColor.pink:
        return '#FFC0CB';
      case ChainColor.purple:
        return '#E6E6FA';
      case ChainColor.blue:
        return '#ADD8E6';
      case ChainColor.green:
        return '#90EE90';
      case ChainColor.orange:
        return '#FFD700';
      case ChainColor.yellow:
        return '#FFFACD';
    }
  }

  /// 序号彩虹色（用于链路编辑页节点序号圆）
  static String rainbowColorByIndex(int index) {
    const colors = [
      '#FFB6C1', // 粉
      '#FFD700', // 黄
      '#87CEEB', // 蓝
      '#98FB98', // 绿
      '#DDA0DD', // 紫
    ];
    return colors[index % colors.length];
  }
}

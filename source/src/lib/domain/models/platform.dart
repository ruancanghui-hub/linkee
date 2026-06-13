/// 平台枚举
/// 用于标识碎片的来源平台
enum Platform {
  /// B站
  bilibili,
  /// 知乎
  zhihu,
  /// 微信公众号
  wechat,
  /// 微博
  weibo,
  /// 小红书
  xiaohongshu,
  /// 通用网页
  web,
  /// 其他平台
  other;

  /// 从 URL 自动推断平台
  static Platform fromUrl(String url) {
    final lower = url.toLowerCase();
    if (lower.contains('bilibili.com') || lower.contains('b23.tv')) {
      return Platform.bilibili;
    } else if (lower.contains('zhihu.com')) {
      return Platform.zhihu;
    } else if (lower.contains('mp.weixin.qq.com')) {
      return Platform.wechat;
    } else if (lower.contains('weibo.com')) {
      return Platform.weibo;
    } else if (lower.contains('xiaohongshu.com') || lower.contains('xhslink.com')) {
      return Platform.xiaohongshu;
    } else if (lower.contains('douyin.com') || lower.contains('bytedance.com')) {
      return Platform.other; // 抖音暂归为其他
    } else if (lower.contains('kuaishou.com') ||
        lower.contains('kuaishou.cn') ||
        lower.contains('chenzhongtech.com') ||
        lower.contains('gifshow.com')) {
      return Platform.other; // 快手暂归为 other，displayName 单独映射
    }
    return Platform.web;
  }

  /// 显示名称（用于 UI）
  String get displayName {
    switch (this) {
      case Platform.bilibili:
        return 'B站';
      case Platform.zhihu:
        return '知乎';
      case Platform.wechat:
        return '公众号';
      case Platform.weibo:
        return '微博';
      case Platform.xiaohongshu:
        return '小红书';
      case Platform.web:
        return '网页';
      case Platform.other:
        return '其他';
    }
  }
}

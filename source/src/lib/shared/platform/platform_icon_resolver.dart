import '../../domain/models/platform.dart';

/// 根据链接或平台类型解析 [app_icons_50] 中的 App 图标资源路径。
abstract final class PlatformIconResolver {
  static const _dir = 'assets/images/platform_icons/';

  static const defaultAsset = '${_dir}37_夸克.png';
  static const _defaultWeb = defaultAsset;

  /// URL 关键词 → 图标文件（先匹配先生效）
  static const _urlRules = <({List<String> keys, String file})>[
    (keys: ['hdslb.com', 'bilibili.com', 'b23.tv'], file: '07_B站.png'),
    (keys: ['kuaishou.com', 'kuaishou.cn', 'chenzhongtech.com', 'yximgs.com', 'gifshow.com'], file: '20_快手.png'),
    (keys: ['douyin.com', 'iesdouyin.com', 'amemv.com', 'aweme'], file: '18_抖音.png'),
    (keys: ['mp.weixin.qq.com', 'weixin.qq.com'], file: '01_微信.png'),
    (keys: ['weibo.com', 'weibo.cn'], file: '03_微博.png'),
    (keys: ['xiaohongshu.com', 'xhslink.com', 'xhs.cn'], file: '04_小红书.png'),
    (keys: ['zhihu.com', 'zhuanlan.zhihu.com'], file: '35_百度.png'),
    (keys: ['taobao.com', 'tmall.com', 'fleamarket'], file: '11_淘宝.png'),
    (keys: ['jd.com', '360buy.com'], file: '13_京东.png'),
    (keys: ['pinduoduo.com', 'yangkeduo.com'], file: '12_拼多多.png'),
    (keys: ['meituan.com', 'dianping.com'], file: '27_美团.png'),
    (keys: ['ele.me', 'eleme'], file: '28_饿了么.png'),
    (keys: ['iqiyi.com'], file: '23_爱奇艺.png'),
    (keys: ['youku.com'], file: '24_优酷.png'),
    (keys: ['v.qq.com', 'video.qq.com'], file: '22_腾讯视频.png'),
    (keys: ['music.163.com', 'netease'], file: '26_网易云音乐.png'),
    (keys: ['y.qq.com', 'qqmusic'], file: '25_QQ音乐.png'),
    (keys: ['toutiao.com', 'snssdk.com'], file: '36_今日头条.png'),
    (keys: ['baidu.com'], file: '35_百度.png'),
    (keys: ['quark.cn', 'quark.com'], file: '37_夸克.png'),
    (keys: ['wps.cn', 'kingsoft'], file: '38_WPS.png'),
    (keys: ['dingtalk.com', 'laiwang'], file: '06_钉钉.png'),
    (keys: ['work.weixin.qq.com'], file: '05_企业微信.png'),
    (keys: ['qq.com'], file: '02_QQ.png'),
    (keys: ['alipay.com'], file: '08_支付宝.png'),
    (keys: ['ctrip.com'], file: '32_携程旅行.png'),
    (keys: ['doubao.com', 'bot.doubao'], file: '45_豆包.png'),
  ];

  /// 从分享链接解析图标；无匹配时按 [Platform] 兜底。
  static String resolve({String? url, String? platformName}) {
    final fromUrl = _fromUrl(url);
    if (fromUrl != null) return fromUrl;

    if (platformName != null && platformName.isNotEmpty) {
      final fromPlatform = _fromPlatformName(platformName);
      if (fromPlatform != null) return fromPlatform;
    }

    if (url != null && url.trim().isNotEmpty) {
      return _fromPlatformEnum(Platform.fromUrl(url));
    }

    return _defaultWeb;
  }

  static String? _fromUrl(String? url) {
    final raw = url?.trim() ?? '';
    if (raw.isEmpty) return null;
    final lower = raw.toLowerCase();
    for (final rule in _urlRules) {
      for (final key in rule.keys) {
        if (lower.contains(key)) return '$_dir${rule.file}';
      }
    }
    return null;
  }

  static String? _fromPlatformName(String name) {
    for (final p in Platform.values) {
      if (p.name == name) return _fromPlatformEnum(p);
    }
    return null;
  }

  static String _fromPlatformEnum(Platform platform) {
    switch (platform) {
      case Platform.bilibili:
        return '${_dir}07_B站.png';
      case Platform.zhihu:
        return '${_dir}35_百度.png';
      case Platform.wechat:
        return '${_dir}01_微信.png';
      case Platform.weibo:
        return '${_dir}03_微博.png';
      case Platform.xiaohongshu:
        return '${_dir}04_小红书.png';
      case Platform.web:
        return _defaultWeb;
      case Platform.other:
        return _defaultWeb;
    }
  }
}

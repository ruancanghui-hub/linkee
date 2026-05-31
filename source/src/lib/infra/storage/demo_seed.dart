import 'package:hive/hive.dart';

import '../../domain/models/fragment.dart';
import '../../domain/models/platform.dart';
import 'hive_constants.dart';

/// 首次启动写入演示碎片，便于「从收藏添加」等功能调试。
Future<void> seedDemoFragmentsIfEmpty() async {
  final box = Hive.box<dynamic>(HiveBoxNames.fragments);
  if (box.isNotEmpty) return;

  final demos = [
    Fragment.create(
      url: 'https://www.bilibili.com/video/BVdemo1',
      title: '周末公园野餐 vlog｜和小仓鼠一起晒太阳',
      platform: Platform.bilibili,
      tags: const ['生活记录', '治愈', '可爱'],
    ),
    Fragment.create(
      url: 'https://www.xiaohongshu.com/explore/demo2',
      title: '时间管理入门｜番茄钟工作法笔记',
      platform: Platform.xiaohongshu,
      tags: const ['学习', '干货', '笔记'],
    ),
    Fragment.create(
      url: 'https://www.xiachufang.com/recipe/demo3',
      title: '草莓奶油舒芙蕾｜零失败烘焙教程',
      platform: Platform.web,
      tags: const ['甜品', '烘焙', '教程'],
    ),
  ];

  for (final f in demos) {
    await box.put(f.id, f);
  }
}

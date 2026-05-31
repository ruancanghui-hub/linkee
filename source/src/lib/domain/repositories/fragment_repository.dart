import '../models/fragment.dart';
import '../models/learn_status.dart';
import '../models/platform.dart';

/// 碎片仓储层接口
///
/// 定义碎片数据的增删改查操作。
/// 具体实现待 P1-T4 本地存储层接入时注入。
abstract class FragmentRepository {
  /// 创建碎片
  Future<Fragment> create(Fragment fragment);

  /// 根据 ID 获取碎片
  Future<Fragment?> getById(String id);

  /// 获取所有碎片（按创建时间倒序）
  Future<List<Fragment>> getAll();

  /// 按平台筛选
  Future<List<Fragment>> getByPlatform(Platform platform);

  /// 按学习状态筛选
  Future<List<Fragment>> getByLearnStatus(LearnStatus status);

  /// 获取未入链的碎片（不在任何链路中的碎片）
  Future<List<Fragment>> getUnchained();

  /// 搜索碎片（标题/简介/标签/备注）
  Future<List<Fragment>> search(String keyword);

  /// 更新碎片
  Future<Fragment> update(Fragment fragment);

  /// 删除碎片
  Future<void> delete(String id);

  /// 检查 URL 是否已存在
  Future<bool> existsByUrl(String url);

  /// 按 URL 查找已收藏碎片（用于去重展示）
  Future<Fragment?> findByUrl(String url);

  /// 获取指定 ID 列表的碎片
  Future<List<Fragment>> getByIds(List<String> ids);
}

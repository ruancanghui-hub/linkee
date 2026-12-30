import 'package:hive/hive.dart';
import '../../../domain/models/fragment.dart';
import '../../../domain/models/learn_status.dart';
import '../../../domain/models/platform.dart';
import '../../../domain/repositories/fragment_repository.dart';
import '../../storage/hive_constants.dart';

/// FragmentRepository 的 Hive 实现
class HiveFragmentRepository implements FragmentRepository {
  Box<dynamic> get _box => Hive.box(HiveBoxNames.fragments);

  @override
  Future<Fragment> create(Fragment fragment) async {
    await _box.put(fragment.id, fragment);
    return fragment;
  }

  @override
  Future<Fragment?> getById(String id) async {
    return _box.get(id) as Fragment?;
  }

  @override
  Future<List<Fragment>> getAll() async {
    final fragments = _box.values.cast<Fragment>().toList();
    fragments.sort((a, b) => b.createdAt.compareTo(a.createdAt));
    return fragments;
  }

  @override
  Future<List<Fragment>> getByPlatform(Platform platform) async {
    return _box.values
        .cast<Fragment>()
        .where((f) => f.platform == platform)
        .toList();
  }

  @override
  Future<List<Fragment>> getByLearnStatus(LearnStatus status) async {
    return _box.values
        .cast<Fragment>()
        .where((f) => f.learnStatus == status)
        .toList();
  }

  @override
  Future<List<Fragment>> getUnchained() async {
    // 需要联合 ChainNode 查询，延迟到 ChainRepository 处理
    // 此处返回所有碎片，调用方需过滤
    return _box.values.cast<Fragment>().toList();
  }

  @override
  Future<List<Fragment>> search(String keyword) async {
    final lower = keyword.toLowerCase();
    return _box.values.cast<Fragment>().where((f) {
      return f.title.toLowerCase().contains(lower) ||
          (f.description?.toLowerCase().contains(lower) ?? false) ||
          f.tags.any((t) => t.toLowerCase().contains(lower)) ||
          (f.note?.toLowerCase().contains(lower) ?? false);
    }).toList();
  }

  @override
  Future<Fragment> update(Fragment fragment) async {
    final updated = fragment.copyWith(updatedAt: DateTime.now());
    await _box.put(fragment.id, updated);
    return updated;
  }

  @override
  Future<void> delete(String id) async {
    await _box.delete(id);
  }

  @override
  Future<bool> existsByUrl(String url) async {
    return await findByUrl(url) != null;
  }

  @override
  Future<Fragment?> findByUrl(String url) async {
    for (final f in _box.values.cast<Fragment>()) {
      if (f.url == url) return f;
    }
    return null;
  }

  @override
  Future<List<Fragment>> getByIds(List<String> ids) async {
    return ids
        .map((id) => _box.get(id))
        .whereType<Fragment>()
        .toList();
  }
}

import '../../shared/utils/sp_utils.dart';

/// 本地用户资料（无需登录）
class LocalProfileService {
  static const _keyNickname = 'lianji_local_nickname';
  static const _keyBio = 'lianji_local_bio';
  static const _keyFirstLaunch = 'lianji_first_launch_at';

  static const defaultNickname = '记忆收藏家';
  static const defaultBio = '收藏美好记忆，点亮每一天 ✨';

  Future<void> ensureInitialized() async {
    if (SpUtils.getString(_keyFirstLaunch)?.isNotEmpty != true) {
      await SpUtils.putString(_keyFirstLaunch, DateTime.now().toIso8601String());
    }
    if (SpUtils.getString(_keyNickname)?.isEmpty ?? true) {
      await SpUtils.putString(_keyNickname, defaultNickname);
    }
    if (SpUtils.getString(_keyBio)?.isEmpty ?? true) {
      await SpUtils.putString(_keyBio, defaultBio);
    }
  }

  String get nickname => SpUtils.getString(_keyNickname) ?? defaultNickname;

  String get bio => SpUtils.getString(_keyBio) ?? defaultBio;

  int get joinDays {
    final raw = SpUtils.getString(_keyFirstLaunch);
    if (raw == null || raw.isEmpty) return 1;
    try {
      final first = DateTime.parse(raw);
      final diff = DateTime.now().difference(first).inDays;
      return diff < 1 ? 1 : diff + 1;
    } catch (_) {
      return 1;
    }
  }

  Future<void> saveProfile({required String nickname, required String bio}) async {
    await SpUtils.putString(_keyNickname, nickname.trim());
    await SpUtils.putString(_keyBio, bio.trim());
  }
}

import 'dart:convert';

import 'package:flutter_modular/flutter_modular.dart';
import 'package:get/get.dart';
import 'package:till365/app/routes/app_routes.dart';
import 'package:till365/core/config/env_config.dart';
import 'package:till365/infra/network/data/user_info.dart';
import 'package:till365/infra/network/user_api.dart';
import 'package:till365/shared/utils/my_utils.dart';
import 'package:till365/shared/utils/sheet/my_sheet_utils.dart';
import 'package:till365/shared/utils/sp_utils.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:uuid/uuid.dart';

/// 用户态与本地持久化（自参考工程迁移，去除 GetxService）。
class UserService {
  static const String _keyUserInfo = 'key_user_info';
  static const String _keyDeviceId = 'key_device_id';
  static const String _keyLastLoginTime = 'key_last_login_time';

  final Rxn<UserInfo> currentUser = Rxn<UserInfo>();

  Future<void>? _readyFuture;

  bool get isLoggedIn {
    if (EnvConfig.hasSupabaseConfig) {
      return Supabase.instance.client.auth.currentSession != null;
    }
    return currentUser.value?.account != null;
  }

  String? get token => currentUser.value?.authToken;

  Account? get account => currentUser.value?.account;

  Future<void> ensureReady() {
    return _readyFuture ??= _bootstrap();
  }

  Future<void> _bootstrap() async {
    if (EnvConfig.hasSupabaseConfig) {
      final session = Supabase.instance.client.auth.currentSession;
      if (session == null) {
        await _clearLocalUserData();
      } else {
        await _syncFromSupabaseSession();
      }
      return;
    }
    await _loadUserFromLocal();
    await fetchUserProfile();
  }

  Future<void> _syncFromSupabaseSession() async {
    final session = Supabase.instance.client.auth.currentSession;
    final user = Supabase.instance.client.auth.currentUser;
    if (session != null && user != null) {
      await saveUserToLocal(
        UserInfo(
          account: Account(
            id: user.id,
            nickname:
                user.userMetadata?['nickname'] as String? ??
                user.email ??
                'User',
            email: user.email,
          ),
          authToken: session.accessToken,
          isVip: currentUser.value?.isVip ?? false,
          vipProductId: currentUser.value?.vipProductId,
          vipGrantedAt: currentUser.value?.vipGrantedAt,
        ),
      );
    }
  }

  Future<void> _loadUserFromLocal() async {
    try {
      final userInfoJson = SpUtils.getString(_keyUserInfo);
      if (userInfoJson != null && userInfoJson.isNotEmpty) {
        final userInfoMap = jsonDecode(userInfoJson) as Map<String, dynamic>;
        final userInfo = UserInfo.fromJson(userInfoMap);
        if (userInfo.account == null || userInfo.authToken == null) {
          currentUser.value = null;
          MyUtils.log('从本地加载用户信息为 null');
        } else {
          currentUser.value = userInfo;
          MyUtils.log('从本地加载用户信息成功: ${account?.nickname}');
        }
      }
    } catch (e) {
      MyUtils.log('从本地加载用户信息失败: $e');
      await _clearLocalUserData();
    }
  }

  Future<void> saveUserToLocal(UserInfo userInfo) async {
    currentUser.value = userInfo;
    await SpUtils.putString(_keyUserInfo, jsonEncode(userInfo.toJson()));
    await SpUtils.putInt(
      _keyLastLoginTime,
      DateTime.now().millisecondsSinceEpoch,
    );
    MyUtils.log('用户信息保存到本地成功');
  }

  Future<void> _clearLocalUserData() async {
    currentUser.value = null;
    await SpUtils.remove(_keyUserInfo);
    await SpUtils.remove(_keyLastLoginTime);
  }

  Future<bool> fetchUserProfile() async {
    if (!isLoggedIn) return false;
    try {
      return true;
    } catch (e) {
      MyUtils.log('刷新用户资料异常: $e');
      return false;
    }
  }

  Future<void> updateLocalVipStatus({
    required bool isVip,
    String? vipProductId,
    String? vipGrantedAt,
  }) async {
    final u = currentUser.value;
    if (u == null) return;
    await saveUserToLocal(
      UserInfo(
        account: u.account,
        authToken: u.authToken,
        isVip: isVip,
        vipProductId: vipProductId ?? u.vipProductId,
        vipGrantedAt: vipGrantedAt ?? u.vipGrantedAt,
      ),
    );
  }

  /// 仅更新本地持久化的昵称（不调用远端；Supabase 用户元数据可后续扩展）。
  Future<void> updateLocalProfile({required String nickname}) async {
    final u = currentUser.value;
    if (u == null || u.account == null || u.authToken == null) return;
    final n = nickname.trim();
    if (n.isEmpty) return;
    await saveUserToLocal(
      UserInfo(
        account: u.account!.copyWith(nickname: n),
        authToken: u.authToken,
        isVip: u.isVip,
        vipProductId: u.vipProductId,
        vipGrantedAt: u.vipGrantedAt,
      ),
    );
  }

  /// 演示用登录（不请求真实接口）。
  Future<void> loginDemo({String nickname = 'Demo'}) async {
    final info = UserInfo(
      account: Account(id: '1', nickname: nickname),
      authToken: 'demo-token',
      isVip: false,
    );
    await saveUserToLocal(info);
  }

  /// 调用参考工程同款登录接口（失败时可在外层降级为 [loginDemo]）。
  Future<bool> loginWithApi(String username, String password) async {
    try {
      final response = await UserAPI.login(username, password);
      if (response.code == 200 && response.data != null) {
        await saveUserToLocal(response.data!);
        return true;
      }
      MyUtils.log('登录失败: ${response.code} ${response.errorMsg}');
      return false;
    } catch (e) {
      MyUtils.log('登录异常: $e');
      return false;
    }
  }

  Future<void> logout() async {
    if (EnvConfig.hasSupabaseConfig) {
      await Supabase.instance.client.auth.signOut();
    }
    currentUser.value = null;
    await _clearLocalUserData();
    MyUtils.log('用户已退出登录');
  }

  /// Supabase 邮箱密码登录。
  Future<String?> signInWithSupabase({
    required String email,
    required String password,
  }) async {
    if (!EnvConfig.hasSupabaseConfig) return '未配置 Supabase';
    try {
      final res = await Supabase.instance.client.auth.signInWithPassword(
        email: email.trim(),
        password: password,
      );
      if (res.session != null && res.user != null) {
        await saveUserToLocal(
          UserInfo(
            account: Account(
              id: res.user!.id,
              nickname: res.user!.email ?? 'User',
              email: res.user!.email,
            ),
            authToken: res.session!.accessToken,
            isVip: false,
          ),
        );
        return null;
      }
      return '登录失败';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  /// Supabase 注册（需在控制台开启邮箱注册）。
  Future<String?> signUpWithSupabase({
    required String email,
    required String password,
  }) async {
    if (!EnvConfig.hasSupabaseConfig) return '未配置 Supabase';
    try {
      final res = await Supabase.instance.client.auth.signUp(
        email: email.trim(),
        password: password,
      );
      if (res.session != null && res.user != null) {
        await saveUserToLocal(
          UserInfo(
            account: Account(
              id: res.user!.id,
              nickname: res.user!.email ?? 'User',
              email: res.user!.email,
            ),
            authToken: res.session!.accessToken,
            isVip: false,
          ),
        );
        return null;
      }
      return '请查收邮箱确认链接（若项目要求邮箱验证）';
    } on AuthException catch (e) {
      return e.message;
    } catch (e) {
      return e.toString();
    }
  }

  String getDeviceId() {
    var deviceId = SpUtils.getString(_keyDeviceId) ?? '';
    if (deviceId.isEmpty) {
      deviceId = const Uuid().v4();
      SpUtils.putString(_keyDeviceId, deviceId);
    }
    return deviceId;
  }

  bool needsProfileUpdate() {
    final user = account;
    if (user == null) return false;
    return user.completed == 0;
  }

  bool checkAndLogin() {
    if (!isLoggedIn) {
      MySheetUtils.showConfirmSheet(
        title: 'Please log in to continue.',
        confirmText: 'Login in',
        onConfirm: () {
          Modular.to.navigate(AppRoutes.login);
        },
      );
      return false;
    }
    return true;
  }
}

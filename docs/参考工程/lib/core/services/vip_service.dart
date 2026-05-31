import 'dart:async';
import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter_modular/flutter_modular.dart';
import 'package:in_app_purchase/in_app_purchase.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'package:till365/core/config/env_config.dart';
import 'package:till365/core/services/user_service.dart';
import 'package:till365/shared/utils/my_utils.dart';

import 'iap_service.dart';

/// VIP 权益状态（一次性买断）。
class VipService extends ChangeNotifier {
  VipService(this._iapService);

  final IapService _iapService;

  StreamSubscription<List<PurchaseDetails>>? _purchaseSub;
  ProductDetails? _vipProduct;
  bool _ready = false;
  bool _storeAvailable = false;
  bool _isVip = false;
  bool _isBusy = false;
  String? _lastMessage;

  ProductDetails? get vipProduct => _vipProduct;
  bool get ready => _ready;
  bool get storeAvailable => _storeAvailable;
  bool get isVip => _isVip;
  bool get isBusy => _isBusy;
  String? get lastMessage => _lastMessage;
  bool get isLoggedIn => Modular.get<UserService>().isLoggedIn;
  bool get canPurchaseVip =>
      !_isBusy && !_isVip && _storeAvailable && _vipProduct != null;

  Future<void> initialize() async {
    if (_ready) return;
    _setBusy(true);
    try {
      _storeAvailable = await _iapService.isAvailable();
      if (!_storeAvailable) {
        _lastMessage = '内购服务暂不可用，请稍后重试。';
      }
      await _refreshProduct();
      await refreshVipStatus();
      _purchaseSub ??= _iapService.purchaseStream.listen(
        _handlePurchaseUpdates,
        onError: (Object e, StackTrace st) {
          MyUtils.log('VipService.purchaseStream: $e $st');
          _lastMessage = '购买监听异常，请重试。';
          notifyListeners();
        },
      );
      _ready = true;
    } finally {
      _setBusy(false);
    }
  }

  Future<void> _refreshProduct() async {
    if (!_storeAvailable) {
      _vipProduct = null;
      return;
    }
    final res = await _iapService.queryProducts({
      IapService.vipLifetimeProductId,
    });
    if (res.error != null) {
      _lastMessage = '商品拉取失败：${res.error!.message}';
      _vipProduct = null;
      return;
    }
    if (res.notFoundIDs.contains(IapService.vipLifetimeProductId)) {
      _lastMessage = '未找到 VIP 商品，请检查 App Store Connect 产品 ID。';
      _vipProduct = null;
      return;
    }
    _vipProduct = res.productDetails.firstWhere(
      (e) => e.id == IapService.vipLifetimeProductId,
      orElse: () => res.productDetails.first,
    );
    _lastMessage = null;
  }

  Future<void> purchaseVip() async {
    if (!_ready) {
      await initialize();
    }
    final gateReason = _purchaseGateReason();
    if (gateReason != null) {
      _lastMessage = gateReason;
      notifyListeners();
      return;
    }
    _setBusy(true);
    try {
      await _iapService.buyNonConsumable(_vipProduct!);
      _lastMessage = '已发起购买，请在系统弹窗中确认。';
    } catch (e, st) {
      MyUtils.log('VipService.purchaseVip: $e $st');
      _lastMessage = '发起购买失败，请重试。';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  String? _purchaseGateReason() {
    if (_isBusy) return '正在处理中，请稍候。';
    if (_isVip) return 'VIP 已激活，无需重复购买。';
    if (!_storeAvailable) return '内购服务暂不可用，请稍后重试。';
    if (_vipProduct == null) return 'VIP 商品未就绪，请稍后再试。';
    if (!isLoggedIn) return '请先登录账号后再购买 VIP。';
    return null;
  }

  Future<void> restorePurchases() async {
    if (!_ready) {
      await initialize();
    }
    _setBusy(true);
    try {
      await _iapService.restorePurchases();
      _lastMessage = '正在恢复购买记录，请稍候。';
    } catch (e, st) {
      MyUtils.log('VipService.restorePurchases: $e $st');
      _lastMessage = '恢复购买失败，请重试。';
    } finally {
      _setBusy(false);
      notifyListeners();
    }
  }

  Future<void> refreshVipStatus() async {
    if (!EnvConfig.hasSupabaseConfig) {
      _isVip = false;
      notifyListeners();
      return;
    }
    try {
      final uid = Supabase.instance.client.auth.currentUser?.id;
      if (uid == null) {
        _isVip = false;
        notifyListeners();
        return;
      }
      final row = await Supabase.instance.client
          .from('user_entitlements')
          .select('is_vip,vip_product_id,vip_granted_at')
          .eq('user_id', uid)
          .maybeSingle();
      _isVip = (row?['is_vip'] as bool?) ?? false;
      await Modular.get<UserService>().updateLocalVipStatus(
        isVip: _isVip,
        vipProductId: row?['vip_product_id'] as String?,
        vipGrantedAt: row?['vip_granted_at'] as String?,
      );
    } catch (e, st) {
      MyUtils.log('VipService.refreshVipStatus: $e $st');
    }
    notifyListeners();
  }

  Future<void> _handlePurchaseUpdates(List<PurchaseDetails> purchases) async {
    for (final purchase in purchases) {
      switch (purchase.status) {
        case PurchaseStatus.pending:
          _lastMessage = '正在处理交易，请稍候。';
          notifyListeners();
          break;
        case PurchaseStatus.error:
          _lastMessage = purchase.error?.message ?? '购买失败，请重试。';
          notifyListeners();
          break;
        case PurchaseStatus.canceled:
          _lastMessage = '已取消购买。';
          notifyListeners();
          break;
        case PurchaseStatus.purchased:
        case PurchaseStatus.restored:
          final ok = await _verifyPurchaseWithServer(purchase);
          if (ok) {
            _lastMessage = 'VIP 解锁成功。';
          }
          await _iapService.completePurchase(purchase);
          notifyListeners();
          break;
      }
    }
  }

  Future<bool> _verifyPurchaseWithServer(PurchaseDetails purchase) async {
    if (!EnvConfig.hasSupabaseConfig) {
      _lastMessage = '未配置 Supabase，无法完成服务端验单。';
      return false;
    }

    final uid = Supabase.instance.client.auth.currentUser?.id;
    if (uid == null) {
      _lastMessage = '请先登录账号后再购买 VIP。';
      return false;
    }

    try {
      final payload = <String, dynamic>{
        'platform': defaultTargetPlatform.name,
        'product_id': purchase.productID,
        'purchase_id': purchase.purchaseID,
        'transaction_date': purchase.transactionDate,
        'source': purchase.status.name,
        'verification_data': {
          'local_verification_data':
              purchase.verificationData.localVerificationData,
          'server_verification_data':
              purchase.verificationData.serverVerificationData,
          'source': purchase.verificationData.source,
        },
      };

      final res = await Supabase.instance.client.functions.invoke(
        'verify_ios_purchase',
        body: payload,
      );
      final data = _asMap(res.data);
      final isVip = data['is_vip'] as bool?;
      if (isVip == true) {
        _isVip = true;
        await Modular.get<UserService>().updateLocalVipStatus(
          isVip: true,
          vipProductId: data['vip_product_id'] as String?,
          vipGrantedAt: data['vip_granted_at'] as String?,
        );
        return true;
      }
      _lastMessage = (data['message'] as String?) ?? '验单未通过。';
      return false;
    } catch (e, st) {
      MyUtils.log('VipService._verifyPurchaseWithServer: $e $st');
      _lastMessage = '服务端验单失败，请稍后重试。';
      return false;
    }
  }

  Map<String, dynamic> _asMap(dynamic raw) {
    if (raw is Map<String, dynamic>) return raw;
    if (raw is Map) return Map<String, dynamic>.from(raw);
    if (raw is String && raw.isNotEmpty) {
      final decoded = jsonDecode(raw);
      if (decoded is Map) return Map<String, dynamic>.from(decoded);
    }
    return <String, dynamic>{};
  }

  void _setBusy(bool v) {
    _isBusy = v;
    notifyListeners();
  }

  @override
  void dispose() {
    _purchaseSub?.cancel();
    super.dispose();
  }
}

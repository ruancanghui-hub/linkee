import 'package:in_app_purchase_platform_interface/in_app_purchase_platform_interface.dart';

/// iOS 内购能力封装（一次性买断产品）。
///
/// 使用 [InAppPurchasePlatform] 接口以便在单元测试中注入 mock。
class IapService {
  static const String vipLifetimeProductId =
      'com.yucheng.plugindemo.vip.lifetime';

  /// 允许注入 mock 用于单元测试。
  final InAppPurchasePlatform _platform;

  /// 默认构造函数使用真实的 [InAppPurchasePlatform.instance]。
  IapService({InAppPurchasePlatform? platform})
      : _platform = platform ?? InAppPurchasePlatform.instance;

  String? _lastQueryError;
  DateTime? _lastQueryAt;

  /// 购买状态变更流。
  Stream<List<PurchaseDetails>> get purchaseStream => _platform.purchaseStream;

  /// 最近一次 queryProducts 返回的错误信息（无错误时为 null）。
  String? get lastQueryError => _lastQueryError;

  /// 最近一次 queryProducts 的调用时间。
  DateTime? get lastQueryAt => _lastQueryAt;

  /// 检查应用内购买是否可用。
  Future<bool> isAvailable() => _platform.isAvailable();

  /// 查询产品详情列表。
  Future<ProductDetailsResponse> queryProducts(Set<String> productIds) async {
    _lastQueryAt = DateTime.now();
    final response = await _platform.queryProductDetails(productIds);
    _lastQueryError = response.error?.message;
    return response;
  }

  /// 购买不可消耗产品。
  Future<bool> buyNonConsumable(ProductDetails product) {
    final param = PurchaseParam(productDetails: product);
    return _platform.buyNonConsumable(purchaseParam: param);
  }

  /// 恢复已购产品。
  Future<void> restorePurchases({String? applicationUserName}) =>
      _platform.restorePurchases(applicationUserName: applicationUserName);

  /// 完成购买流程（仅对 pending 的购买有效）。
  Future<void> completePurchase(PurchaseDetails purchase) async {
    if (purchase.pendingCompletePurchase) {
      await _platform.completePurchase(purchase);
    }
  }
}

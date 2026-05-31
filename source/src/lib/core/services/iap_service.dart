import 'package:in_app_purchase/in_app_purchase.dart';

/// iOS 内购能力封装（一次性买断产品）。
class IapService {
  static const String vipLifetimeProductId =
      'com.yucheng.plugindemo.vip.lifetime';

  final InAppPurchase _inApp = InAppPurchase.instance;
  String? _lastQueryError;
  DateTime? _lastQueryAt;

  Stream<List<PurchaseDetails>> get purchaseStream => _inApp.purchaseStream;
  String? get lastQueryError => _lastQueryError;
  DateTime? get lastQueryAt => _lastQueryAt;

  Future<bool> isAvailable() => _inApp.isAvailable();

  Future<ProductDetailsResponse> queryProducts(Set<String> productIds) async {
    _lastQueryAt = DateTime.now();
    final response = await _inApp.queryProductDetails(productIds);
    _lastQueryError = response.error?.message;
    return response;
  }

  Future<void> buyNonConsumable(ProductDetails product) {
    final param = PurchaseParam(productDetails: product);
    return _inApp.buyNonConsumable(purchaseParam: param);
  }

  Future<void> restorePurchases() => _inApp.restorePurchases();

  Future<void> completePurchase(PurchaseDetails purchase) async {
    if (purchase.pendingCompletePurchase) {
      await _inApp.completePurchase(purchase);
    }
  }
}

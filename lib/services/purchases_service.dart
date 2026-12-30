import 'storage_service.dart';

/// Purchase abstraction ready for `in_app_purchase` (Play Billing / StoreKit).
abstract interface class PurchasesService {
  static const String removeAdsProductId = 'gridpop_remove_ads';

  /// Formatted display price (open decision: finalize before store launch).
  String get removeAdsDisplayPrice;

  Future<bool> purchaseRemoveAds();
  Future<bool> restorePurchases();
}

/// Offline purchase adapter persisting receipts locally so Restore Purchases
/// can be verified end-to-end before linking Play Billing / StoreKit.
class OfflinePurchasesService implements PurchasesService {
  OfflinePurchasesService(this._storage);

  final StorageService _storage;

  @override
  String get removeAdsDisplayPrice => '₹149';

  @override
  Future<bool> purchaseRemoveAds() async {
    await _storage.writeJson(StorageKeys.purchaseReceipt, {
      'productId': PurchasesService.removeAdsProductId,
      'purchasedAt': DateTime.now().toUtc().toIso8601String(),
      'sandbox': true,
    });
    return true;
  }

  @override
  Future<bool> restorePurchases() async {
    final receipt = await _storage.readJson(StorageKeys.purchaseReceipt);
    return receipt?['productId'] == PurchasesService.removeAdsProductId;
  }
}

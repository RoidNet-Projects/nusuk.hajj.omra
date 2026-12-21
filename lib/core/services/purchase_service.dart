import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/iap_config.dart';
import 'ad_service.dart';

/// Remove-ads lifetime purchase via RevenueCat.
///
/// Fail-safe by design: if RevenueCat fails or has no key, ads simply
/// stay as they are and every piece of content stays open. A cached
/// entitlement keeps ads removed offline.
class PurchaseService {
  static const String _cacheKey = 'remove_ads_owned';

  /// True once the user owns the remove-ads purchase.
  static final ValueNotifier<bool> adsRemoved = ValueNotifier<bool>(false);

  static bool _configured = false;

  static Future<void> init() async {
    // Cached entitlement first, so ads never flash for an owner.
    try {
      final prefs = await SharedPreferences.getInstance();
      if (prefs.getBool(_cacheKey) ?? false) {
        _setOwned(true);
      }
    } catch (e) {
      debugPrint('PurchaseService: cache read error: $e');
    }
    try {
      await Purchases.configure(
        PurchasesConfiguration(IAPConfig.revenueCatApiKey),
      );
      _configured = true;
      Purchases.addCustomerInfoUpdateListener((info) {
        _applyCustomerInfo(info);
      });
      final info = await Purchases.getCustomerInfo();
      _applyCustomerInfo(info);
    } catch (e) {
      // Store/RevenueCat unavailable: keep ads, keep content open.
      debugPrint('PurchaseService: init error: $e');
    }
  }

  static void _applyCustomerInfo(CustomerInfo info) {
    final active =
        info.entitlements.all[IAPConfig.entitlementId]?.isActive ?? false;
    _setOwned(active);
  }

  static void _setOwned(bool owned) {
    adsRemoved.value = owned;
    AdService.setAdsRemoved(owned);
    SharedPreferences.getInstance()
        .then((prefs) => prefs.setBool(_cacheKey, owned))
        .catchError((Object e) {
      debugPrint('PurchaseService: cache write error: $e');
      return false;
    });
  }

  /// The remove-ads package with the real store price, or null when the
  /// store cannot be reached / the product is not live yet.
  static Future<Package?> loadRemoveAdsPackage() async {
    if (!_configured) return null;
    try {
      final offerings = await Purchases.getOfferings();
      final current = offerings.current;
      if (current == null) return null;
      for (final package in current.availablePackages) {
        if (package.storeProduct.identifier ==
            IAPConfig.removeAdsProductId) {
          return package;
        }
      }
      return current.lifetime;
    } catch (e) {
      debugPrint('PurchaseService: offerings error: $e');
      return null;
    }
  }

  /// Returns true when the purchase completed and ads are removed.
  /// Throws a [PurchasesErrorCode] based exception on store errors;
  /// user cancellation returns false without an error.
  static Future<bool> buyRemoveAds(Package package) async {
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _applyCustomerInfo(result.customerInfo);
      return adsRemoved.value;
    } on PurchasesErrorCode catch (e) {
      if (e == PurchasesErrorCode.purchaseCancelledError) return false;
      rethrow;
    }
  }

  /// Returns true when a previous purchase was restored.
  static Future<bool> restore() async {
    final info = await Purchases.restorePurchases();
    _applyCustomerInfo(info);
    return adsRemoved.value;
  }
}

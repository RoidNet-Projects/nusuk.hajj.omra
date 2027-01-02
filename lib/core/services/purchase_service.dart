import 'package:flutter/foundation.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../config/iap_config.dart';
import 'ad_service.dart';

/// Two separate one-time purchases via RevenueCat (Muhammad 2027-01-02):
///
/// - Remove Ads lifetime (entitlement `pro`): ads off forever only.
///   Existing buyers keep exactly what they bought; the premium
///   package is NOT included.
/// - Nusuk premium package (entitlement `premium`, higher price):
///   the full personal package forever, plus ads off for one month
///   from the purchase date.
///
/// Fail-safe: if RevenueCat fails, content stays open, the package
/// stays locked, and ads stay as they are. Cached entitlements keep
/// owners working offline.
class PurchaseService {
  static const String _adsCacheKey = 'remove_ads_owned';
  static const String _premiumCacheKey = 'premium_package_owned';
  static const String _premiumDateCacheKey = 'premium_purchase_date';

  /// True when ads must not show: remove-ads owner forever, or premium
  /// owner inside the included one-month ads-off period.
  static final ValueNotifier<bool> adsRemoved = ValueNotifier<bool>(false);

  /// True once the user owns the full premium package (forever).
  static final ValueNotifier<bool> packageOwned = ValueNotifier<bool>(false);

  static bool _configured = false;
  static bool _proOwned = false;
  static DateTime? _premiumPurchaseDate;

  static Future<void> init() async {
    // Cached entitlements first, so owners never see locks or ads flash.
    try {
      final prefs = await SharedPreferences.getInstance();
      _proOwned = prefs.getBool(_adsCacheKey) ?? false;
      final premium = prefs.getBool(_premiumCacheKey) ?? false;
      _premiumPurchaseDate =
          DateTime.tryParse(prefs.getString(_premiumDateCacheKey) ?? '');
      _apply(premiumOwned: premium);
    } catch (e) {
      debugPrint('PurchaseService: cache read error: $e');
    }
    try {
      await Purchases.configure(
        PurchasesConfiguration(IAPConfig.revenueCatApiKey),
      );
      _configured = true;
      Purchases.addCustomerInfoUpdateListener(_applyCustomerInfo);
      final info = await Purchases.getCustomerInfo();
      _applyCustomerInfo(info);
    } catch (e) {
      // Store/RevenueCat unavailable: keep ads, keep content open.
      debugPrint('PurchaseService: init error: $e');
    }
  }

  static void _applyCustomerInfo(CustomerInfo info) {
    _proOwned =
        info.entitlements.all[IAPConfig.entitlementId]?.isActive ?? false;
    final premium =
        info.entitlements.all[IAPConfig.premiumEntitlementId];
    final premiumOwned = premium?.isActive ?? false;
    _premiumPurchaseDate =
        DateTime.tryParse(premium?.latestPurchaseDate ?? '');
    _apply(premiumOwned: premiumOwned);
    SharedPreferences.getInstance().then((prefs) {
      prefs.setBool(_adsCacheKey, _proOwned);
      prefs.setBool(_premiumCacheKey, premiumOwned);
      final date = _premiumPurchaseDate;
      if (date != null) {
        prefs.setString(_premiumDateCacheKey, date.toIso8601String());
      } else {
        prefs.remove(_premiumDateCacheKey);
      }
    }).catchError((Object e) {
      debugPrint('PurchaseService: cache write error: $e');
      return false;
    });
  }

  static void _apply({required bool premiumOwned}) {
    packageOwned.value = premiumOwned;
    final date = _premiumPurchaseDate;
    final premiumAdsOff = premiumOwned &&
        date != null &&
        DateTime.now().isBefore(
          date.add(const Duration(days: IAPConfig.premiumAdsOffDays)),
        );
    adsRemoved.value = _proOwned || premiumAdsOff;
    AdService.setAdsRemoved(adsRemoved.value);
  }

  /// Exact store package for [productId] with the real price, or null
  /// when the store cannot be reached / product is not live yet.
  /// Exact match only: never substitute the other product.
  static Future<Package?> _loadPackage(String productId) async {
    if (!_configured) return null;
    try {
      final offerings = await Purchases.getOfferings();
      for (final offering in offerings.all.values) {
        for (final package in offering.availablePackages) {
          if (package.storeProduct.identifier == productId) return package;
        }
      }
      return null;
    } catch (e) {
      debugPrint('PurchaseService: offerings error: $e');
      return null;
    }
  }

  static Future<Package?> loadRemoveAdsPackage() =>
      _loadPackage(IAPConfig.removeAdsProductId);

  static Future<Package?> loadPremiumPackage() =>
      _loadPackage(IAPConfig.premiumProductId);

  static Future<bool> _buy(Package package, bool premium) async {
    try {
      final result = await Purchases.purchase(PurchaseParams.package(package));
      _applyCustomerInfo(result.customerInfo);
      return premium ? packageOwned.value : adsRemoved.value;
    } on PurchasesErrorCode catch (e) {
      if (e == PurchasesErrorCode.purchaseCancelledError) return false;
      rethrow;
    }
  }

  /// Buy remove-ads lifetime. Returns true when ads are removed.
  static Future<bool> buyRemoveAds(Package package) => _buy(package, false);

  /// Buy the full premium package. Returns true when it is unlocked.
  static Future<bool> buyPremium(Package package) => _buy(package, true);

  /// Restore both purchases. Returns (adsRemoved, packageOwned).
  static Future<(bool, bool)> restore() async {
    final info = await Purchases.restorePurchases();
    _applyCustomerInfo(info);
    return (adsRemoved.value, packageOwned.value);
  }
}

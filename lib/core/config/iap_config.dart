import 'dart:io';

/// Two separate one-time purchases (Muhammad decision 2027-01-02):
/// 1. Remove Ads lifetime: ads off forever, nothing else. Existing
///    buyers keep exactly what they bought.
/// 2. Nusuk premium package (higher price): the full personal package
///    forever, plus ads off for one month from purchase.
/// All Hajj/Umrah content stays free for everyone either way.
class IAPConfig {
  static const String entitlementId = 'pro';
  static const String removeAdsProductId =
      'com.roidnet.nusuk.hajj.omra.remove_ads_lifetime';
  static const String premiumEntitlementId = 'premium';
  static const String premiumProductId =
      'com.roidnet.nusuk.hajj.omra.premium_package_lifetime';

  /// Ads-off period included with the premium package.
  static const int premiumAdsOffDays = 30;

  // RevenueCat public SDK keys (project projeb1034ed, nusuk.hajj.omra).
  static const String revenueCatApiKeyAndroid =
      'goog_JXKWybHKyQsLjJTISITmVYcUIxJ';
  static const String revenueCatApiKeyIos =
      'appl_ZzwuSGhLZqJzdValHSLoZfWODeb';

  static String get revenueCatApiKey =>
      Platform.isIOS ? revenueCatApiKeyIos : revenueCatApiKeyAndroid;
}

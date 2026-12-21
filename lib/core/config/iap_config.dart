import 'dart:io';

/// Single remove-ads lifetime purchase (Muhammad decision 2026-12-21).
/// No content is locked; this only removes ads, forever.
class IAPConfig {
  static const String entitlementId = 'pro';
  static const String removeAdsProductId =
      'com.roidnet.nusuk.hajj.omra.remove_ads_lifetime';

  // RevenueCat public SDK keys (project projeb1034ed, nusuk.hajj.omra).
  static const String revenueCatApiKeyAndroid =
      'goog_JXKWybHKyQsLjJTISITmVYcUIxJ';
  static const String revenueCatApiKeyIos =
      'appl_ZzwuSGhLZqJzdValHSLoZfWODeb';

  static String get revenueCatApiKey =>
      Platform.isIOS ? revenueCatApiKeyIos : revenueCatApiKeyAndroid;
}

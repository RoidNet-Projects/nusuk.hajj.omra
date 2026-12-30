import 'dart:io';

class AdConfig {
  // AdMob App IDs
  static const String admobAppIdAndroid = 'ca-app-pub-1953373847953177~4357403552';
  static const String admobAppIdIos = 'ca-app-pub-1953373847953177~8219562179';

  static String get admobAppId => Platform.isAndroid ? admobAppIdAndroid : admobAppIdIos;

  // AdMob Unit IDs
  static const String bannerAndroid = 'ca-app-pub-1953373847953177/9833145418';
  static const String bannerIos = 'ca-app-pub-1953373847953177/1890925148';
  static String get bannerAdUnitId => Platform.isAndroid ? bannerAndroid : bannerIos;

  static const String interstitialAndroid = 'ca-app-pub-1953373847953177/5893900400';
  static const String interstitialIos = 'ca-app-pub-1953373847953177/3407754047';
  static String get interstitialAdUnitId => Platform.isAndroid ? interstitialAndroid : interstitialIos;

  static const String nativeAndroid = 'ca-app-pub-1953373847953177/1963620211';
  static const String nativeIos = 'ca-app-pub-1953373847953177/5431377928';
  static String get nativeAdUnitId => Platform.isAndroid ? nativeAndroid : nativeIos;

  static const String rewardedAndroid = 'ca-app-pub-1953373847953177/9557813244';
  static const String rewardedIos = 'ca-app-pub-1953373847953177/4882952398'; // Using Rewarded Interstitial for iOS as per info
  static String get rewardedAdUnitId => Platform.isAndroid ? rewardedAndroid : rewardedIos;

  static const String appOpenAndroid = 'ca-app-pub-1953373847953177/2975383781';
  static const String appOpenIos = 'ca-app-pub-1953373847953177/3946905865';
  static String get appOpenAdUnitId => Platform.isAndroid ? appOpenAndroid : appOpenIos;

  // Unity Ads
  static const String unityGameIdAndroid = '6113355';
  static const String unityGameIdIos = '6113354';
  static String get unityGameId => Platform.isAndroid ? unityGameIdAndroid : unityGameIdIos;

  // Petal Ads (Huawei)
  static const String petalBannerId = 'm4f6banrxh';
  static const String petalInterstitialId = 't0drfrqbuz';
  static const String petalNativeId = 'y1qji33c2l';
  static const String petalRewardedId = 'v9h6w366r0';
  static const String petalSplashId = 'h6ke0hk31j';

  // Compliance Toggles for AdMob / App Review
  // We can easily disable native ads or others here.
  static const bool enableNativeAds = true;
  static const bool enableBannerAds = true;
  static const bool enableInterstitialAds = true;
  static const bool enableAppOpenAds = true;
  static const bool enableRewardedAds = true;
}

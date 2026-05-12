---
name: flutter-ads
description: Set up ad monetization for Flutter apps with mediation (Bidding + Waterfall), AdMob or Unity LevelPlay as primary, UMP consent, and age-appropriate ad targeting for Android, iOS, and Huawei.
license: MIT
metadata:
  type: flutter
  workflow: ads-monetization
---

## What I do
- Configure ad monetization using **mediation with Bidding** (NOT manual waterfall)
- Set up Unity LevelPlay or AppLovin MAX as mediation platform
- Add adapter networks (AdMob, Meta, Mintegral, AppLovin, etc.) — IDs go in the **mediation dashboard**, NOT in app code
- Implement UMP (User Messaging Platform) consent when required
- Apply age-appropriate ad settings (COPPA, TFUA)
- Create ad placement strategy for banner, interstitial, rewarded, and native ads

## When to use me
Use this when setting up or modifying ad monetization in a Flutter project. Load this skill when the user mentions ads, AdMob, Unity Ads, mediation, or ad revenue.

---

## CRITICAL: BIDDING ONLY

### ⚠️ ALWAYS use Bidding. Manual waterfall is deprecated and inefficient.

In our standard, we use **Unity LevelPlay** as the main mediation platform with **AdMob** and **UnityAds** as adapters in a full Bidding environment. This ensures maximum revenue and the highest fill rates without manual management.

### How our Bidding system works:
1. **Real-time competition**: All networks (AdMob, Unity, etc.) bid simultaneously for every impression.
2. **Highest bid wins**: The system automatically serves the ad from the network that pays the most.
3. **Minimal latency**: Managed by the ironSource/LevelPlay SDK.
4. **All managed server-side**: You configure networks in the mediation dashboard, NOT in app code.

---

## STEP 1: CHOOSE MEDIATION PLATFORM

Ask the user:

1. **Mediation platform**: Unity LevelPlay or AppLovin MAX?
2. **Mediation App Key** (from the mediation dashboard)
3. **Adapter networks** to add in the dashboard (AdMob, Meta, Mintegral, Pangle, etc.)
4. **Ad Unit IDs** (from the mediation dashboard — Banner, Interstitial, Rewarded per platform)
5. **Target age group**: Under 13 / 13-17 / 18+? (Affects COPPA/TFUA)
6. **UMP consent required?**: Based on age group and target regions

**Important**: Adapter network IDs (AdMob, Mintegral, etc.) are configured in the **mediation dashboard**, NOT in the app code. The app only needs the mediation platform's SDK and App Key.

---

## STEP 2: DETERMINE AGE SETTINGS

| Age Group | COPPA | TFUA | UMP Consent | Ad Content |
|-----------|-------|------|-------------|------------|
| Under 13 (Children) | `tagForChildDirectedTreatment: true` | `tagForUnderAgeOfConsent: true` | Required | Child-safe only |
| 13-17 (Teens) | `false` | `tagForUnderAgeOfConsent: true` | Required | General |
| 18+ (Adults) | `false` | `false` | Required (EEA) | General |

- Do NOT over-restrict. Only apply what's necessary for store approval.
- These settings are configured in the mediation SDK initialization.

---

## STEP 3: AD NETWORK CONFIG FILE

Create a dedicated config file for ad IDs (as specified by user):

```dart
class AdConfig {
  // ── Mediation Platform ──
  // Unity LevelPlay App Key (from LevelPlay dashboard)
  static const String levelPlayAppKey = '{LEVELPLAY_APP_KEY}';

  // ── Ad Unit IDs (from LevelPlay dashboard) ──
  static const String bannerAdUnitId = '{BANNER_AD_UNIT}';
  static const String interstitialAdUnitId = '{INTERSTITIAL_AD_UNIT}';
  static const String rewardedAdUnitId = '{REWARDED_AD_UNIT}';
  static const String nativeAdUnitId = '{NATIVE_AD_UNIT}';

  // ── Adapter network IDs go in the MEDIATION DASHBOARD, not here ──
}
```

---

## STEP 4: UNITY LEVELPLAY (RECOMMENDED)

Unity LevelPlay is Unity's official mediation platform (formerly ironSource).
Supports Bidding + automatic Waterfall + all major networks.

### Flutter Package
```yaml
dependencies:
  unity_levelplay_mediation: ^9.2.0
```

### Android Setup (`android/app/build.gradle`)
```groovy
dependencies {
    // Required by LevelPlay SDK
    implementation 'com.google.android.gms:play-services-appset:16.0.2'
    implementation 'com.google.android.gms:play-services-ads-identifier:18.0.1'
    implementation 'com.google.android.gms:play-services-basement:18.3.0'
}
```

### iOS Setup (`ios/Runner/Info.plist`)
```xml
<!-- SKAdNetwork for ironSource/Unity LevelPlay -->
<key>SKAdNetworkItems</key>
<array>
    <dict>
        <key>SKAdNetworkIdentifier</key>
        <string>su67r6k2v3.skadnetwork</string>
    </dict>
</array>
```

### iOS Podfile (if using `use_frameworks!`)
```ruby
use_frameworks! :linkage => :static
```

### Initialize
```dart
import 'package:unity_levelplay_mediation/unity_levelplay_mediation.dart';

Future<void> initLevelPlay() async {
  final initRequest = LevelPlayInitRequest.builder(AdConfig.levelPlayAppKey).build();
  await LevelPlay.init(initRequest: initRequest, initListener: _initListener);
}
```

### Interstitial
```dart
final _interstitialAd = LevelPlayInterstitialAd(adUnitId: AdConfig.interstitialAdUnitId);

// In initState:
_interstitialAd.setListener(_interstitialListener);

// Load:
_interstitialAd.loadAd();

// Show:
if (await _interstitialAd.isAdReady()) {
  _interstitialAd.showAd(placement: 'Default');
}
```

### Rewarded
```dart
final _rewardedAd = LevelPlayRewardedAd(adUnitId: AdConfig.rewardedAdUnitId);

// In initState:
_rewardedAd.setListener(_rewardedListener);

// Load:
_rewardedAd.loadAd();

// Show:
if (await _rewardedAd.isAdReady()) {
  _rewardedAd.showAd(placement: 'Default');
}
```

### Banner (Widget)
```dart
final _bannerKey = GlobalKey<LevelPlayBannerAdViewState>();

// In build:
LevelPlayBannerAdView(
  key: _bannerKey,
  adUnitId: AdConfig.bannerAdUnitId,
  adSize: LevelPlayAdSize.BANNER,
  listener: _bannerListener,
  onPlatformViewCreated: () {
    _bannerKey.currentState?.loadAd();
  },
)
```

### Adding Adapter Networks (Dashboard, NOT code!)
1. Go to Unity LevelPlay Dashboard → Setup → Mediation
2. Add AdMob, Mintegral, Meta, etc. as mediated networks
3. Enter each network's App ID and Ad Unit IDs in the dashboard
4. Enable Bidding for supported networks
5. The SDK handles the rest automatically — no code changes needed

---

## STEP 5: APPLOVIN MAX (ALTERNATIVE)

AppLovin MAX is another popular mediation platform with strong Bidding support.

### Flutter Package
```yaml
dependencies:
  applovin_max: ^latest
```

### Initialize
```dart
import 'package:applovin_max/applovin_max.dart';

AppLovinMAX.initialize(AppLovinMAX.isInitialized ? '' : AdConfig.applovinSdkKey);
```

### Adding networks: Configure in AppLovin MAX dashboard — same as LevelPlay.

---

## STEP 6: UMP CONSENT (User Messaging Platform)

### When to Use
- Required for apps targeting EEA/UK users
- Required when using personalized ads
- Required for child-directed apps

### Implementation
```dart
import 'package:google_userMessagingPlatform/google_userMessagingPlatform.dart';

Future<void> requestConsent() async {
  final consentInfo = await ConsentInformation.instance.requestConsentInfoUpdate(
    ConsentRequestParameters(),
  );

  if (consentInfo.isConsentFormAvailable) {
    await ConsentForm.instance.loadAndShowConsentFormIfRequired();
  }

  final canRequestAds = await ConsentInformation.instance.canRequestAds();
}
```

### Flow
1. Call `requestConsent()` BEFORE initializing ads
2. On app launch (Splash screen) after Firebase init
3. Only proceed with ad init after consent is handled
4. Cache consent status — don't re-ask unnecessarily

---

## STEP 7: AD PLACEMENT STRATEGY

### Banner Ads
- Bottom of screen, above navigation if present
- Use the mediation platform's banner widget
- Auto-refresh handled by SDK
- Collapse when no ad fills (avoid empty space)

### Interstitial Ads
- Show between content transitions (e.g., after saving wallpaper, between tool usages)
- Frequency cap: max 1 per 2-3 minutes
- NEVER show on app launch or return from background
- Load in background, show when ready
- Respect `isAdReady()` — don't block user

### Rewarded Ads
- User-initiated ONLY (explicit button/tap to watch)
- Clear reward explanation before showing
- Handle reward callback before dismissing
- Provide fallback if ad fails to load (don't block feature)

### Native Ads
- Match app's design system
- Clearly marked as "Ad" / "Sponsored"
- Blend with content but remain identifiable

---

## STEP 8: HMS ADS (Huawei)

If the app supports Huawei AND does NOT have Google Play Services:

- The mediation SDK (LevelPlay / MAX) may not work well on HMS devices
- Use HMS Ads Kit (Petal Ads) directly for HMS-only devices
- Detect HMS vs GMS at runtime using MethodChannel (see flutter-hms skill)
- Keep mediation SDK for GMS devices
- HMS Ad Unit IDs are configured in Huawei AppGallery Connect dashboard

---

## STEP 9: SKADNETWORK (iOS)

Required for iOS ad attribution. Add to Info.plist (handled by `flutter-ios-compliance` skill).

Also add mediation platform-specific SKAdNetwork IDs (e.g., LevelPlay: `su67r6k2v3.skadnetwork`).

---

## IMPORTANT REMINDERS

1. **NEVER implement manual waterfall in code** — use a mediation platform (LevelPlay/MAX)
2. Adapter network IDs go in the **mediation dashboard**, NOT in app code
3. NEVER click your own ads during testing
4. Use test ad unit IDs during development
5. Test on real devices, not emulators (for ad rendering)
6. Remove test mode before release
7. Keep ad SDKs updated to latest stable versions
8. Monitor fill rate and eCPM in the mediation dashboard
9. Respect user consent choices — never bypass UMP
10. For child-directed apps: strictly follow COPPA/TFUA guidelines

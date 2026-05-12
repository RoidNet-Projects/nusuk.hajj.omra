---
name: flutter-hms
description: Integrate Huawei Mobile Services (HMS) into Flutter apps including HMS Analytics, HMS Ads, HMS Push, and runtime detection between GMS and HMS devices.
license: MIT
metadata:
  type: flutter
  workflow: huawei-services
---

## What I do
- Set up Huawei Mobile Services (HMS) for Flutter apps targeting Huawei AppGallery
- Configure HMS Analytics, HMS Ads, and HMS Push
- Implement runtime detection between GMS and HMS devices
- Create abstraction layers for seamless fallback between Firebase and HMS
- Handle agconnect-services.json configuration

## When to use me
Use this when adding Huawei support to a Flutter app, configuring HMS kits, or creating a dual-GMS/HMS build. Load this skill when the user mentions Huawei, HMS, AppGallery, or agconnect.

---

## STEP 1: GATHER HMS INFORMATION

Ask the user:

1. **HMS Config File**: Path to `agconnect-services.json`
2. **HMS features needed**: Analytics, Ads, Push (all three are standard)
3. **HMS Ad Unit IDs**: Banner, Interstitial, Rewarded (if using HMS Ads)
4. **Huawei IAP**: Does this app support Huawei in-app purchases? (handled by `flutter-iap` skill)
5. **Is this a NEW Huawei integration or updating an existing one?**

---

## STEP 2: HMS PLUGIN DEPENDENCIES

### pubspec.yaml
```yaml
dependencies:
  # HMS Core
  huawei_push: ^latest
  huawei_analytics: ^latest
  huawei_ads: ^latest
  huawei_iap: ^latest  # Only if Huawei IAP is enabled

  # Platform detection
  device_info_plus: ^latest
```

### Android Setup

#### 1. Add `agconnect-services.json`
Place in `android/app/` directory.

#### 2. Repository configuration (`android/build.gradle`)
```groovy
allprojects {
    repositories {
        google()
        mavenCentral()
        maven { url 'https://developer.huawei.com/repo/' }
    }
}
```

#### 3. App-level build.gradle (`android/app/build.gradle`)
```groovy
android {
    // ...
}

dependencies {
    implementation 'com.huawei.agconnect:agconnect-core:1.9.1.301'
}

apply plugin: 'com.huawei.agconnect'
```

#### 4. Root build.gradle (`android/build.gradle`)
```groovy
buildscript {
    dependencies {
        classpath 'com.huawei.agconnect:agcp:1.9.1.301'
    }
}
```

---

## STEP 3: GMS/HMS RUNTIME DETECTION

### Platform Service Detector
```dart
import 'dart:io';
import 'package:flutter/services.dart';

class PlatformService {
  static const _channel = MethodChannel('com.roidnet/platform_detect');

  static bool? _hasGms;
  static bool? _hasHms;

  static Future<bool> hasGms() async {
    if (_hasGms != null) return _hasGms!;
    if (!Platform.isAndroid) {
      _hasGms = false;
      return false;
    }
    try {
      _hasGms = await _channel.invokeMethod('hasGms') ?? false;
    } on PlatformException {
      _hasGms = false;
    }
    return _hasGms!;
  }

  static Future<bool> hasHms() async {
    if (_hasHms != null) return _hasHms!;
    if (!Platform.isAndroid) {
      _hasHms = false;
      return false;
    }
    try {
      _hasHms = await _channel.invokeMethod('hasHms') ?? false;
    } on PlatformException {
      _hasHms = false;
    }
    return _hasHms!;
  }

  static Future<bool> shouldUseHms() async {
    final gms = await hasGms();
    final hms = await hasHms();
    return !gms && hms;
  }
}
```

### Android Native (Kotlin)
Create `android/app/src/main/kotlin/com/roidnet/{app}/PlatformDetectPlugin.kt`:

```kotlin
package com.roidnet.{app}

import android.content.Context
import android.content.pm.PackageManager
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class PlatformDetectPlugin {
    companion object {
        fun registerWith(flutterEngine: FlutterEngine, context: Context) {
            MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.roidnet/platform_detect")
                .setMethodCallHandler { call, result ->
                    when (call.method) {
                        "hasGms" -> result.success(hasGms(context))
                        "hasHms" -> result.success(hasHms(context))
                        else -> result.notImplemented()
                    }
                }
        }

        private fun hasGms(context: Context): Boolean {
            return try {
                context.packageManager.getPackageInfo("com.google.android.gms", 0)
                true
            } catch (e: PackageManager.NameNotFoundException) {
                false
            }
        }

        private fun hasHms(context: Context): Boolean {
            return try {
                context.packageManager.getPackageInfo("com.huawei.hwid", 0)
                true
            } catch (e: PackageManager.NameNotFoundException) {
                false
            }
        }
    }
}
```

Register in `MainActivity.kt`:
```kotlin
class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        PlatformDetectPlugin.registerWith(flutterEngine, this)
    }
}
```

---

## STEP 4: ANALYTICS ABSTRACTION

### Abstract Analytics Service
```dart
abstract class AnalyticsService {
  Future<void> init();
  Future<void> logEvent(String name, {Map<String, dynamic>? params});
  Future<void> setUserId(String id);
  Future<void> setUserProperty(String name, String value);
  Future<void> logScreenView(String screenName);
}

class FirebaseAnalyticsService implements AnalyticsService {
  final FirebaseAnalytics _analytics = FirebaseAnalytics.instance;

  @override
  Future<void> init() async {}

  @override
  Future<void> logEvent(String name, {Map<String, dynamic>? params}) async {
    await _analytics.logEvent(name: name, parameters: params);
  }

  @override
  Future<void> setUserId(String id) async {
    await _analytics.setUserId(id: id);
  }

  @override
  Future<void> setUserProperty(String name, String value) async {
    await _analytics.setUserProperty(name: name, value: value);
  }

  @override
  Future<void> logScreenView(String screenName) async {
    await _analytics.logScreenView(screenName: screenName);
  }
}

class HMSAnalyticsService implements AnalyticsService {
  @override
  Future<void> init() async {
    await HMSAnalytics().init();
  }

  @override
  Future<void> logEvent(String name, {Map<String, dynamic>? params}) async {
    await HMSAnalytics().logEvent(name, params ?? {});
  }

  @override
  Future<void> setUserId(String id) async {
    await HMSAnalytics().setUserId(id);
  }

  @override
  Future<void> setUserProperty(String name, String value) async {
    await HMSAnalytics().setUserProfile(name, value);
  }

  @override
  Future<void> logScreenView(String screenName) async {
    await HMSAnalytics().logEvent('screen_view', {'screen_name': screenName});
  }
}
```

### Factory
```dart
class AnalyticsFactory {
  static AnalyticsService? _instance;

  static Future<AnalyticsService> getInstance() async {
    if (_instance != null) return _instance!;
    final useHms = await PlatformService.shouldUseHms();
    _instance = useHms ? HMSAnalyticsService() : FirebaseAnalyticsService();
    await _instance!.init();
    return _instance!;
  }
}
```

---

## STEP 5: HMS ADS SETUP

### When to Show HMS Ads
Only on devices without Google Play Services.

### HMS Ads Configuration
```dart
class HMSAdConfig {
  static const String bannerAdSlotId = '{HMS_BANNER_SLOT}';
  static const String interstitialAdSlotId = '{HMS_INTERSTITIAL_SLOT}';
  static const String rewardedAdSlotId = '{HMS_REWARDED_SLOT}';
}
```

### Ad Provider Abstraction
```dart
abstract class AdProvider {
  Future<void> loadBanner();
  Future<void> showInterstitial();
  Future<void> showRewarded({required Function onReward});
  Widget getBannerAdWidget();
}

class AdMobProvider implements AdProvider {
  // ... AdMob implementation (from flutter-ads skill)
}

class HMSAdProvider implements AdProvider {
  // ... HMS Ads implementation
}

class AdProviderFactory {
  static Future<AdProvider> getProvider() async {
    final useHms = await PlatformService.shouldUseHms();
    return useHms ? HMSAdProvider() : AdMobProvider();
  }
}
```

---

## STEP 6: HMS PUSH NOTIFICATIONS

### Setup
```dart
class HMSPushService {
  static Future<void> init() async {
    final useHms = await PlatformService.shouldUseHms();
    if (!useHms) return;

    await HmsPush.init();
    final token = await HmsPush.getToken();
    if (token != null) {
      // Send token to your server
    }
  }
}
```

### Android Manifest
```xml
<service
    android:name=".HmsPushService"
    android:exported="false">
    <intent-filter>
        <action android:name="com.huawei.push.action.MESSAGING_EVENT" />
    </intent-filter>
</service>
```

---

## STEP 7: INITIALIZATION FLOW

### Main.dart Setup
```dart
Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Detect platform
  final useHms = await PlatformService.shouldUseHms();

  // Initialize analytics
  final analytics = await AnalyticsFactory.getInstance();

  // Initialize push
  if (useHms) {
    await HMSPushService.init();
  } else {
    // Firebase messaging init (if used)
  }

  // Initialize ads
  final adProvider = await AdProviderFactory.getProvider();

  runApp(MyApp(
    analytics: analytics,
    adProvider: adProvider,
  ));
}
```

---

## STEP 8: HUAWEI APPGALLERY SUBMISSION NOTES

### Requirements
- HMS Core must be declared as dependency
- App signing via AppGallery Connect
- Screenshots for phones AND tablets
- Age rating classification
- Content description in EN + AR

### Build Configuration
- Build two APKs: one for GMS devices, one for HMS devices
- OR build a single APK with both GMS and HMS (larger size but simpler distribution)
- Use flavor-based builds if separating:

```groovy
android {
    flavorDimensions "services"
    productFlavors {
        gms {
            dimension "services"
        }
        hms {
            dimension "services"
        }
    }
}
```

---

## IMPORTANT REMINDERS

1. ALWAYS check GMS/HMS availability at runtime before using any service
2. NEVER assume Google Play Services exists on all Android devices
3. Use abstraction layers for analytics, ads, and push
4. Keep Firebase AND HMS configs in the project (both `google-services.json` and `agconnect-services.json`)
5. Test on a real Huawei device (no emulator can simulate HMS accurately)
6. HMS plugin versions must match HMS Core SDK versions
7. Huawei AppGallery review process differs from Google Play - plan accordingly

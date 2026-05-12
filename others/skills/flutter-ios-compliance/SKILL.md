---
name: flutter-ios-compliance
description: Ensure Flutter apps comply with Apple App Store requirements including ATT, privacy permissions localization, SKAdNetwork, ATS, iPad Share Sheet fix, wallpaper workaround, and code signing configuration.
license: MIT
metadata:
  type: flutter
  workflow: ios-compliance
---

## What I do
- Implement App Tracking Transparency (ATT) prompt correctly
- Localize all iOS permission strings (EN + AR)
- Configure SKAdNetwork with 30+ identifiers for ad attribution
- Fix iPad Share Sheet crash with anchor point
- Handle wallpaper-setting limitation on iOS
- Set up App Transport Security (ATS) bypass for ads
- Configure code signing and entitlements

## When to use me
Use this when preparing a Flutter app for iOS App Store submission, fixing iOS-specific crashes, handling permissions, or configuring signing. Load this skill for EVERY project that targets iOS.

---

## STEP 1: APP TRACKING TRANSPARENCY (ATT)

### Why
Apple REJECTS apps that:
- Track users without ATT permission
- Don't explain why they need tracking
- Call tracking APIs before getting permission

### Dependencies
```yaml
dependencies:
  app_tracking_transparency: ^latest
```

### Implementation - Splash Screen with Delay
The ATT prompt MUST be shown after the app is in active state. Use a 1.2 second delay:

```dart
import 'package:app_tracking_transparency/app_tracking_transparency.dart';

class SplashPage extends StatefulWidget {
  @override
  State<SplashPage> createState() => _SplashPageState();
}

class _SplashPageState extends State<SplashPage> {
  @override
  void initState() {
    super.initState();
    _initApp();
  }

  Future<void> _initApp() async {
    // 1. Initialize Firebase first
    await Firebase.initializeApp();

    // 2. Wait for app to be fully active (required by Apple)
    await Future.delayed(const Duration(milliseconds: 1200));

    // 3. Request ATT permission
    if (Platform.isIOS) {
      try {
        final status = await AppTrackingTransparency.requestTrackingAuthorization();
        // status: notDetermined, restricted, denied, authorized
      } catch (e) {
        // ATT not available (e.g., iOS < 14.5)
      }
    }

    // 4. Initialize ads AFTER ATT
    await _initAds();

    // 5. Navigate to home
    _navigateToHome();
  }
}
```

### ATT in Info.plist
```xml
<key>NSUserTrackingUsageDescription</key>
<string>This identifier will be used to deliver personalized ads to you.</string>
```

This MUST be localized (see Step 2).

---

## STEP 2: PERMISSION LOCALIZATION (InfoPlist.strings)

### Why
Apple REJECTS apps that show English-only permission dialogs for Arabic users.

### Structure
```
ios/Runner/
  en.lproj/
    InfoPlist.strings
  ar.lproj/
    InfoPlist.strings
```

### Create language folders
In Xcode project or via file system:
1. Create `ios/Runner/en.lproj/` directory
2. Create `ios/Runner/ar.lproj/` directory
3. Add `InfoPlist.strings` to each

### English (`ios/Runner/en.lproj/InfoPlist.strings`)
```
"NSPhotoLibraryUsageDescription" = "This app needs access to your photo library to save images.";
"NSCameraUsageDescription" = "This app needs access to your camera to take photos.";
"NSUserTrackingUsageDescription" = "This identifier will be used to deliver personalized ads to you.";
"CFBundleDisplayName" = "{APP_NAME_EN}";
```

### Arabic (`ios/Runner/ar.lproj/InfoPlist.strings`)
```
"NSPhotoLibraryUsageDescription" = "يحتاج هذا التطبيق إلى الوصول إلى مكتبة الصور لحفظ الصور.";
"NSCameraUsageDescription" = "يحتاج هذا التطبيق إلى الوصول إلى الكاميرا لالتقاط الصور.";
"NSUserTrackingUsageDescription" = "سيتم استخدام هذا المعرف لتقديم إعلانات مخصصة لك.";
"CFBundleDisplayName" = "{APP_NAME_AR}";
```

### Xcode Project Configuration
Ensure `InfoPlist.strings` files are added to the Xcode project with:
- File inspector → Localization → English / Arabic checked
- Build phases → Copy Bundle Resources includes both files

---

## STEP 3: SKADNETWORK IDENTIFIERS

### Why
Without SKAdNetwork identifiers, iOS ad attribution fails, causing low fill rates and empty ad spaces.

### Add to `ios/Runner/Info.plist`
```xml
<key>SKAdNetworkItems</key>
<array>
  <!-- Google AdMob -->
  <dict><key>SKAdNetworkIdentifier</key><string>cstr6suwn9.skadnetwork</string></dict>
  <!-- Meta (Facebook) -->
  <dict><key>SKAdNetworkIdentifier</key><string>v9uttp7k9n.skadnetwork</string></dict>
  <!-- AppLovin -->
  <dict><key>SKAdNetworkIdentifier</key><string>pwa73g5rg2.skadnetwork</string></dict>
  <!-- ironSource -->
  <dict><key>SKAdNetworkIdentifier</key><string>su67r6k2v3.skadnetwork</string></dict>
  <!-- Pangle -->
  <dict><key>SKAdNetworkIdentifier</key><string>kbd757ywx3.skadnetwork</string></dict>
  <!-- Unity Ads -->
  <dict><key>SKAdNetworkIdentifier</key><string>4dzt52r2t5.skadnetwork</string></dict>
  <!-- Vungle -->
  <dict><key>SKAdNetworkIdentifier</key><string>gta9lk7p23.skadnetwork</string></dict>
  <!-- Mintegral -->
  <dict><key>SKAdNetworkIdentifier</key><string>pw3gkd0ayh.skadnetwork</string></dict>
  <!-- InMobi -->
  <dict><key>SKAdNetworkIdentifier</key><string>2g3u9pn9a9.skadnetwork</string></dict>
  <!-- Smaato -->
  <dict><key>SKAdNetworkIdentifier</key><string>9t245vhmpl.skadnetwork</string></dict>
  <!-- Chartboost -->
  <dict><key>SKAdNetworkIdentifier</key><string>f38h6k47mb.skadnetwork</string></dict>
  <!-- AdColony -->
  <dict><key>SKAdNetworkIdentifier</key><string>4pfyvq9l8r.skadnetwork</string></dict>
  <!-- Liftoff (Vungle) -->
  <dict><key>SKAdNetworkIdentifier</key><string>eqhxz8m8av.skadnetwork</string></dict>
  <!-- Moloco -->
  <dict><key>SKAdNetworkIdentifier</key><string>9rd8ekm57m.skadnetwork</string></dict>
  <!-- Digital Turbine -->
  <dict><key>SKAdNetworkIdentifier</key><string>mv8wzc7zm7.skadnetwork</string></dict>
  <!-- Ogury -->
  <dict><key>SKAdNetworkIdentifier</key><string>cs7k9p235m.skadnetwork</string></dict>
  <!-- Remerge -->
  <dict><key>SKAdNetworkIdentifier</key><string>hdw39p4zct.skadnetwork</string></dict>
  <!-- Criteo -->
  <dict><key>SKAdNetworkIdentifier</key><string>n9x2a789qt.skadnetwork</string></dict>
  <!-- Yahoo -->
  <dict><key>SKAdNetworkIdentifier</key><string>k67y5r3h7f.skadnetwork</string></dict>
  <!-- Tapjoy -->
  <dict><key>SKAdNetworkIdentifier</key><string>xdxy5jg7ep.skadnetwork</string></dict>
  <!-- MyTarget -->
  <dict><key>SKAdNetworkIdentifier</key><string>n6fk4affm7.skadnetwork</string></dict>
  <!-- StartApp -->
  <dict><key>SKAdNetworkIdentifier</key><string>5l3t4wjm22.skadnetwork</string></dict>
  <!-- Yandex -->
  <dict><key>SKAdNetworkIdentifier</key><string>z7f5d62l95.skadnetwork</string></dict>
  <!-- Jumpstart (JoyTap) -->
  <dict><key>SKAdNetworkIdentifier</key><string>7953blbmhg.skadnetwork</string></dict>
  <!-- Crossinstall -->
  <dict><key>SKAdNetworkIdentifier</key><string>s39g8k73mm.skadnetwork</string></dict>
  <!-- Adikteev -->
  <dict><key>SKAdNetworkIdentifier</key><string>mrb7qry73h.skadnetwork</string></dict>
  <!-- Aarki -->
  <dict><key>SKAdNetworkIdentifier</key><string>t38b2kh725.skadnetwork</string></dict>
  <!-- Jampp -->
  <dict><key>SKAdNetworkIdentifier</key><string>nl5mtck7nl.skadnetwork</string></dict>
  <!-- Carbon -->
  <dict><key>SKAdNetworkIdentifier</key><string>5mvpg8a7vn.skadnetwork</string></dict>
  <!-- Opera -->
  <dict><key>SKAdNetworkIdentifier</key><string>henu2t2323.skadnetwork</string></dict>
</array>
```

---

## STEP 4: APP TRANSPORT SECURITY (ATS)

### Why
Some ad networks serve content over HTTP. Without ATS bypass, ads may fail to load.

### Add to `ios/Runner/Info.plist`
```xml
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>
```

### Important
- This is required for maximum ad fill rate
- Apple allows this for ad-serving apps
- Document the reason in app review notes if asked

---

## STEP 5: IPAD SHARE SHEET CRASH FIX

### The Problem
iPadOS requires a `sharePositionOrigin` (anchor point) when presenting a share sheet. Without it, the app CRASHES.

### Solution
```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

Future<void> shareContent({
  required String text,
  required BuildContext context,
  Rect? sharePositionOrigin,
}) async {
  await SharePlus.instance.share(
    ShareParams(
      text: text,
      sharePositionOrigin: Platform.isIOS
          ? (sharePositionOrigin ?? _getDefaultOrigin(context))
          : null,
    ),
  );
}

Rect _getDefaultOrigin(BuildContext context) {
  final box = context.findRenderObject() as RenderBox?;
  if (box != null) {
    return box.localRect;
  }
  return const Rect.fromLTWH(0, 0, 100, 100);
}
```

### Usage in UI (with Builder for RenderBox)
```dart
Builder(
  builder: (context) {
    return ListTile(
      title: Text(AppLocalizations.of(context)!.shareApp),
      onTap: () async {
        final box = context.findRenderObject() as RenderBox;
        await shareContent(
          text: 'Check out ${AppConfig.appNameEn}!',
          context: context,
          sharePositionOrigin: box.localRect,
        );
      },
    );
  },
)
```

### Rule
- EVERY `share_plus` call on iOS MUST include `sharePositionOrigin`
- Use `Builder` widget to capture the tap position
- This applies to: share app, share image, share anything

---

## STEP 6: WALLPAPER WORKAROUND (iOS)

### The Problem
iOS blocks apps from setting wallpaper programmatically. Apps that try will CRASH or be REJECTED by Apple.

### Solution: Save to Gallery Instead
```dart
import 'dart:io';
import 'package:image_gallery_saver_plus/image_gallery_saver_plus.dart';

Future<void> setWallpaper({
  required String imagePath,
  required BuildContext context,
}) async {
  if (Platform.isIOS) {
    // On iOS: Save to gallery and instruct user
    final result = await ImageGallerySaverPlus.saveFile(
      imagePath,
      quality: 100,
      name: 'wallpaper_${DateTime.now().millisecondsSinceEpoch}',
    );

    if (context.mounted) {
      ScaffoldMessenger.of(context).clearSnackBars();
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            AppLocalizations.of(context)!.imageSavedToGallery,
          ),
          duration: const Duration(seconds: 3),
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  } else {
    // On Android: Use wallpaper manager
    // Implement Android-specific wallpaper setting
  }
}
```

### Rule
- NEVER attempt to call iOS wallpaper APIs
- ALWAYS save to gallery on iOS
- ALWAYS show clear instructions to the user
- This prevents app rejection and crashes

---

## STEP 7: CODE SIGNING & ENTITLEMENTS

### Runner.entitlements
Create `ios/Runner/Runner.entitlements`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>aps-environment</key>
    <string>production</string>
    <key>com.apple.developer.in-app-payments</key>
    <array>
        <string>merchant.com.roidnet.{PROJECT}</string>
    </array>
</dict>
</plist>
```

### Build Settings (in Xcode project or via build configuration)
- `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`
- `CODE_SIGN_IDENTITY = Apple Distribution`
- `DEVELOPMENT_TEAM = {TEAM_ID}`
- `PROVISIONING_PROFILE_SPECIFIER = {PROVISIONING_PROFILE}`

### Codemagic Configuration
Since there is NO local Mac, all signing is handled in Codemagic:
- Upload signing certificate (.p12) to Codemagic
- Upload provisioning profile to Codemagic
- Configure `CODE_SIGN_ENTITLEMENTS` path in Codemagic workflow
- Use manual code signing in Xcode project settings

---

## STEP 8: ADDITIONAL INFO.PLIST CONFIGURATION

### Required Entries
```xml
<!-- App Display Name -->
<key>CFBundleDisplayName</key>
<string>{APP_NAME_EN}</string>

<!-- Supported Interface Orientations -->
<key>UISupportedInterfaceOrientations</key>
<array>
    <string>UIInterfaceOrientationPortrait</string>
</array>

<!-- Photo Library Access -->
<key>NSPhotoLibraryUsageDescription</key>
<string>This app needs access to save images to your photo library.</string>

<!-- Camera Access (if needed) -->
<key>NSCameraUsageDescription</key>
<string>This app needs camera access.</string>

<!-- App Transport Security -->
<key>NSAppTransportSecurity</key>
<dict>
    <key>NSAllowsArbitraryLoads</key>
    <true/>
</dict>

<!-- ATT -->
<key>NSUserTrackingUsageDescription</key>
<string>This identifier will be used to deliver personalized ads to you.</string>

<!-- SKAdNetwork -->
<key>SKAdNetworkItems</key>
<array>
    <!-- See Step 3 -->
</array>

<!-- Google AdMob -->
<key>GADApplicationIdentifier</key>
<string>{ADMOB_APP_ID}</string>

<!-- UIStatusBarStyle -->
<key>UIStatusBarStyle</key>
<string>UIStatusBarStyleLightContent</string>

<!-- UIViewControllerBasedStatusBarAppearance -->
<key>UIViewControllerBasedStatusBarAppearance</key>
<false/>
```

---

## COMPLIANCE CHECKLIST

Before submitting to App Store, verify ALL of the following:

- [ ] ATT prompt shown with 1.2s delay after app active
- [ ] `NSUserTrackingUsageDescription` localized in EN + AR
- [ ] `NSPhotoLibraryUsageDescription` localized in EN + AR
- [ ] All permission strings localized (not just English)
- [ ] SKAdNetworkItems includes 30+ identifiers
- [ ] ATS allows arbitrary loads
- [ ] iPad Share Sheet has `sharePositionOrigin`
- [ ] Wallpaper feature saves to gallery on iOS (not set directly)
- [ ] `Runner.entitlements` exists and is referenced in build settings
- [ ] `CODE_SIGN_ENTITLEMENTS` path is correct
- [ ] Privacy Policy URL is accessible
- [ ] App Review Guidelines compliance
- [ ] No private API usage
- [ ] No hardcoded permission strings in Info.plist (use InfoPlist.strings)
- [ ] StoreKit testing completed

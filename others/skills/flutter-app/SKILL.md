---
name: flutter-app
description: Master Flutter app creation skill for Android, iOS, and Huawei. Handles project setup, config, settings page, UI guidelines, CI/CD awareness, and orchestrates all other flutter skills.
license: MIT
metadata:
  type: flutter
  workflow: app-creation
---

## What I do
- Create and configure Flutter projects for Android + iOS + Huawei
- Gather all required project information before writing any code
- Set up a unified config system (no hardcoding)
- Build a complete Settings page with all RoidNet standards
- Apply UI design guidelines based on app type
- Support both new projects and modifications to existing ones

## When to use me
Use this when creating a new Flutter app, adding features to an existing one, or setting up the project foundation. This is the master skill that orchestrates all other flutter skills.

---

## CRITICAL RULES

1. NEVER hardcode values. Everything goes through AppConfig
2. NEVER build locally. CI/CD is: GitHub Actions (Android) + Codemagic (iOS)
3. No Mac available. iOS-specific configs must be handled purely in code
4. All external links use UTM tracking: `?utm_source={package_suffix}`
5. Package suffix = package name without `com.roidnet` prefix
6. ALWAYS ask before proceeding with any step
7. Use latest stable Flutter version and latest stable package versions
8. Riverpod for state management (flutter_riverpod + riverpod_annotation + riverpod_generator)
9. GoRouter for routing/navigation
10. Min SDK: Android 21+ (API level 21) / iOS 13+

---

## STEP 1: GATHER INFORMATION

Ask the user ALL of the following questions BEFORE writing any code:

### Project Type
- Is this a NEW project or an EXISTING project being modified?
- If existing: What features need to be added/changed?

### App Identity
- Package name (e.g., `com.roidnet.wallpaper.pinks`) - used for BOTH Android and iOS
- App name in English
- App name in Arabic
- App type (wallpaper, utility, content, religious, etc.)
- App icon file path

### Firebase
- `google-services.json` file path (Android)
- `GoogleService-Info.plist` file path (iOS)

### HMS (Huawei)
- `agconnect-services.json` file path (if supporting Huawei)
- Is Huawei support needed?

### Ads Configuration
- Primary ad network: AdMob or Unity Ads?
- AdMob App ID
- Unity Game ID (if Unity is primary)
- Adapter networks to include (select from: AppLovin, Meta Audience Network, ironSource, Pangle/Vungle, Mintegral, etc.)
- Target age group for the app (affects ad targeting and COPPA/TFUA settings)
- Is UMP (User Messaging Platform) consent required? (depends on age group and region)

### IAP / Subscriptions
- Approach: native `in_app_purchase` or RevenueCat?
- Android subscription/product IDs (from Google Play Console)
- iOS subscription/product IDs (from App Store Connect)
- Is Huawei IAP supported? If yes: Huawei product IDs

### Ad Network Config File
- Ask user for the file path where ad network IDs are stored (e.g., a config file or ad unit IDs)

---

## STEP 2: PROJECT STRUCTURE

### New Project Setup

```bash
flutter create --org com.roidnet --project-name {project_name} --platforms android,ios {project_name}
```

### Directory Structure

```
lib/
  main.dart
  app.dart
  core/
    config/
      app_config.dart
      app_routes.dart
    constants/
      app_constants.dart
      app_assets.dart
    utils/
      platform_utils.dart
      url_utils.dart
      share_utils.dart
    theme/
      app_theme.dart
      app_colors.dart
      app_typography.dart
    services/
      analytics_service.dart
      feedback_service.dart
      rating_service.dart
    widgets/
      double_back_to_close.dart
      adaptive_scaffold.dart
  features/
    home/
    settings/
      presentation/
        pages/
          settings_page.dart
        widgets/
          settings_section.dart
          settings_tile.dart
          feedback_dialog.dart
    splash/
    viewer/ (if applicable)
  l10n/
    app_en.arb
    app_ar.arb
```

---

## STEP 3: UNIFIED APP CONFIG

Create `lib/core/config/app_config.dart` - ALL app-specific values in one place:

```dart
class AppConfig {
  static const String appNameEn = '{APP_NAME_EN}';
  static const String appNameAr = '{APP_NAME_AR}';
  static const String packageName = '{PACKAGE_NAME}';

  static String get packageSuffix => packageName.replaceFirst('com.roidnet.', '');

  static const String admobAppId = '{ADMOB_APP_ID}';
  static const String unityGameId = '{UNITY_GAME_ID}';

  static const bool supportsHuawei = {SUPPORTS_HUAWEI};
  static const bool isReligiousApp = {IS_RELIGIOUS};

  static const String feedbackCollection = 'feedback';

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get roidnetUrl => 'https://roidnet.com/';
  static String get whatsappUrl => 'https://wa.me/905510185488';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';
}
```

---

## STEP 4: SETTINGS PAGE

The Settings page MUST contain ALL of the following items in this order:

### 1. Language Change
- Toggle or dropdown to switch between English and Arabic
- Saves preference to SharedPreferences
- Restarts the app with new locale (or uses Riverpod StateNotifier)
- Default: device locale, fallback: English

### 2. Rate App
- Shows a popup dialog first asking "Did you like the app?" (localized)
- If YES: triggers `in_app_review` package to open native store review
- If native review fails: opens store URL directly
- If NO / "I have a suggestion": opens feedback form

### 3. Feedback / Suggestion
- Opens feedback dialog with text field
- On submit: saves to Firebase Firestore `feedback` collection
- Firestore rules:
```
rules_version = '2';
service cloud.firestore {
  match /databases/{database}/documents {
    match /feedback/{document=**} {
      allow create: if true;
      allow read, update, delete: if false;
    }
  }
}
```
- Feedback document structure: `{ message, timestamp, appVersion, platform, language }`

### 4. Share App
- Uses `share_plus` package
- On iPad: MUST provide `sharePositionOrigin` via `Builder` + `RenderBox` to prevent crash
- Share text includes app name + store link

### 5. Privacy Policy
- Opens `AppConfig.privacyPolicyUrl` in browser via `url_launcher`
- URL includes UTM source tracking

### 6. Terms of Use
- Opens `AppConfig.termsOfUseUrl` in browser via `url_launcher`
- URL includes UTM source tracking

### 7. Iqra Academy (Religious Apps ONLY)
- Only shown if `AppConfig.isReligiousApp == true`
- Opens `AppConfig.iqraUrl` in browser
- URL includes UTM source tracking

### 8. Footer
- "Developed by RoidNet" text (localized)
- `www.roidnet.com` linked to `https://roidnet.com/`
- WhatsApp button linked to `https://wa.me/905510185488`
  - "Contact us on WhatsApp for custom app development" (localized)

### 9. Version Number
- Shown at the very bottom
- Auto-read from `package_info_plus` package (reflects pubspec.yaml version)
- Format: "Version X.Y.Z (Build N)"

---

## STEP 5: DOUBLE-TAP BACK TO EXIT

On the main/home screen, implement double-tap back to close:

```dart
import 'package:flutter/material.dart';

class DoubleBackToCloseWrapper extends StatefulWidget {
  final Widget child;
  const DoubleBackToCloseWrapper({super.key, required this.child});

  @override
  State<DoubleBackToCloseWrapper> createState() => _DoubleBackToCloseWrapperState();
}

class _DoubleBackToCloseWrapperState extends State<DoubleBackToCloseWrapper> {
  DateTime? _lastBackPress;

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) {
        if (didPop) return;
        final now = DateTime.now();
        if (_lastBackPress == null ||
            now.difference(_lastBackPress!) > const Duration(seconds: 2)) {
          _lastBackPress = now;
          ScaffoldMessenger.of(context).clearSnackBars();
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text(AppLocalizations.of(context)!.pressBackAgainToExit),
              duration: const Duration(seconds: 2),
              behavior: SnackBarBehavior.floating,
            ),
          );
        } else {
          SystemNavigator.pop();
        }
      },
      child: widget.child,
    );
  }
}
```

---

## STEP 6: SHARE FUNCTIONALITY (ALL PLATFORMS)

```dart
import 'dart:io';
import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';

class ShareUtils {
  static Future<void> shareApp(BuildContext context, GlobalKey? shareKey) async {
    final box = shareKey?.currentContext?.findRenderObject() as RenderBox?;
    final subject = AppLocalizations.of(context)!.shareSubject;
    final text = AppLocalizations.of(context)!.shareText;

    await SharePlus.instance.share(
      ShareParams(
        text: text,
        subject: subject,
        sharePositionOrigin: Platform.isIOS && box != null
            ? box.localRect
            : null,
      ),
    );
  }
}
```

Key points:
- Always pass `sharePositionOrigin` on iOS (prevents iPad crash)
- Use `Builder` widget or `GlobalKey` to get the `RenderBox` of the pressed element
- Pass the `Rect` coordinates so the share sheet knows where to anchor on iPad

---

## STEP 7: UI DESIGN GUIDELINES

When starting a new project, ASK the user about the app type and PROPOSE a design direction:

### Design Decision Matrix

| App Type | Suggested Style | Colors | Typography | Motion |
|----------|----------------|--------|------------|--------|
| Wallpaper / Gallery | Bold, Visual-first | Vibrant gradients | Large display headings | Hero transitions, parallax |
| Utility / Tools | Clean, Functional | Neutral + one accent | Crisp sans-serif | Minimal, purposeful |
| Content / Articles | Editorial, Elegant | Warm, readable | Serif headings + sans body | Scroll-based reveals |
| Religious / Spiritual | Serene, Respectful | Deep blues/golds | Classic, elegant | Subtle fade-ins |

### Design Principles
- Use Material 3 as base with `useMaterial3: true`
- Define a complete color system via `ColorScheme`
- Support dynamic theming (light/dark)
- All colors, text styles, and spacing defined in theme files
- RTL-aware layouts using `Directionality` and `EdgeInsetsDirectional`
- Use `MediaQuery` for responsive design
- Corner radius: consistent throughout (default 12-16dp)
- Spacing: use multiples of 4dp/8dp
- Never use fixed pixel values - use `MediaQuery` or `LayoutBuilder`

### Never Do
- Generic/template-looking UI
- Default Material colors without customization
- Hardcoded strings (always use ARB files)
- Hardcoded dimensions (always use theme constants)

---

## STEP 8: CI/CD AWARENESS

This project does NOT support local building. Key rules:

### Android - GitHub Actions
- Keystore and signing configs are handled in GitHub Actions
- User provides keystore file, key properties, and secrets
- Build command: `flutter build appbundle --release`
- Output: `.aab` file for Google Play

### iOS - Codemagic
- No Mac available - all iOS builds happen on Codemagic
- Signing certificates and provisioning profiles configured in Codemagic dashboard
- Build command: `flutter build ipa --release`
- Manual code signing configurations in `ios/Runner.xcodeproj`:
  - `CODE_SIGN_IDENTITY`
  - `DEVELOPMENT_TEAM`
  - `PROVISIONING_PROFILE_SPECIFIER`
- `Runner.entitlements` file must exist and be referenced in build settings

### Important
- NEVER attempt to run `flutter build ios` locally
- NEVER attempt to run `flutter run` for iOS
- All iOS-specific changes are code-only (Info.plist, entitlements, Podfile, etc.)
- Test iOS changes by committing and triggering Codemagic build

---

## STEP 9: ORCHESTRATION

After gathering information, execute in this order:

1. Create project (if new) or navigate to existing project
2. Set up `pubspec.yaml` with all required dependencies
3. Create `AppConfig` with all gathered values
4. Set up localization (load `flutter-localization` skill)
5. Set up theme and UI (use proposed design direction)
6. Create Settings page with all required items
7. Set up ads (load `flutter-ads` skill)
8. Set up IAP/subscriptions (load `flutter-iap` skill)
9. Apply iOS compliance (load `flutter-ios-compliance` skill)
10. Apply Huawei support if needed (load `flutter-hms` skill)
11. Set up Firebase analytics
12. Set up double-tap back to exit
13. Set up share functionality (with iPad fix)

For EXISTING projects: only execute the relevant steps for the requested changes.

---

## REQUIRED PACKAGES (LATEST STABLE)

### Core
- `flutter_riverpod` + `riverpod_annotation` + `riverpod_generator` (state management)
- `build_runner` + `riverpod_generator` (dev, code generation)
- `go_router` (routing)
- `shared_preferences` (local storage)

### UI
- `google_fonts` (if needed)
- `flutter_svg` (SVG support)
- `cached_network_image` (image caching)
- `shimmer` (loading placeholders)
- `flutter_animate` (animations)

### Services
- `firebase_core` + `firebase_analytics` + `firebase_crashlytics` + `cloud_firestore`
- `package_info_plus` (version info)
- `url_launcher` (external links)
- `share_plus` (sharing)
- `in_app_review` (store review)
- `connectivity_plus` (network check)

### Ads (loaded via flutter-ads skill)
### IAP (loaded via flutter-iap skill)
### HMS (loaded via flutter-hms skill)
### Localization (loaded via flutter-localization skill)

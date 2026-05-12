---
name: flutter-localization
description: Set up English (default) and Arabic localization for Flutter apps with RTL support, language switching from settings, and L10n best practices using flutter_localizations and intl packages.
license: MIT
metadata:
  type: flutter
  workflow: localization
---

## What I do
- Configure Flutter app for English (default) + Arabic localization
- Set up L10n directory structure and ARB files
- Implement RTL (Right-to-Left) support for Arabic
- Add language switching from Settings page
- Save language preference across app restarts

## When to use me
Use this when setting up or modifying localization in a Flutter project. Load this skill when the user mentions localization, L10n, ARB, RTL, language switching, or translations.

---

## STEP 1: CONFIGURATION

### Dependencies (pubspec.yaml)
```yaml
dependencies:
  flutter_localizations:
    sdk: flutter
  intl: ^latest
  shared_preferences: ^latest

flutter:
  generate: true
```

### L10n Configuration (`l10n.yaml` at project root)
```yaml
arb-dir: lib/l10n
template-arb-file: app_en.arb
output-localization-file: app_localizations.dart
output-class: AppLocalizations
synthetic-package: true
```

---

## STEP 2: ARB FILES

### English (`lib/l10n/app_en.arb`) - DEFAULT
```json
{
  "@@locale": "en",

  "appName": "{appName}",
  "@appName": {},

  "settings": "Settings",
  "@settings": {},

  "language": "Language",
  "@language": {},

  "english": "English",
  "@english": {},

  "arabic": "العربية",
  "@arabic": {},

  "rateApp": "Rate App",
  "@rateApp": {},

  "didYouLikeApp": "Did you like the app?",
  "@didYouLikeApp": {},

  "yes": "Yes",
  "@yes": {},

  "iHaveSuggestion": "I have a suggestion",
  "@iHaveSuggestion": {},

  "submitFeedback": "Submit Feedback",
  "@submitFeedback": {},

  "feedbackHint": "Write your suggestion here...",
  "@feedbackHint": {},

  "feedbackSubmitted": "Thank you for your feedback!",
  "@feedbackSubmitted": {},

  "shareApp": "Share App",
  "@shareApp": {},

  "shareSubject": "Check out {appName}",
  "@shareSubject": {
    "placeholders": {
      "appName": { "type": "String" }
    }
  },

  "shareText": "Check out {appName}! Download it now: {storeLink}",
  "@shareText": {
    "placeholders": {
      "appName": { "type": "String" },
      "storeLink": { "type": "String" }
    }
  },

  "privacyPolicy": "Privacy Policy",
  "@privacyPolicy": {},

  "termsOfUse": "Terms of Use",
  "@termsOfUse": {},

  "iqraAcademy": "Iqra Academy",
  "@iqraAcademy": {},

  "developedBy": "Developed by RoidNet",
  "@developedBy": {},

  "contactForDevelopment": "Contact us on WhatsApp for custom app development",
  "@contactForDevelopment": {},

  "version": "Version {version}",
  "@version": {
    "placeholders": {
      "version": { "type": "String" }
    }
  },

  "pressBackAgainToExit": "Press back again to exit",
  "@pressBackAgainToExit": {},

  "imageSavedToGallery": "Image saved successfully! Go to your gallery to set it as wallpaper.",
  "@imageSavedToGallery": {},

  "retry": "Retry",
  "@retry": {},

  "loading": "Loading...",
  "@loading": {},

  "error": "Something went wrong",
  "@error": {},

  "noInternet": "No internet connection",
  "@noInternet": {},

  "premium": "Premium",
  "@premium": {},

  "upgradeToPremium": "Upgrade to Premium",
  "@upgradeToPremium": {},

  "restorePurchases": "Restore Purchases",
  "@restorePurchases": {},

  "subscribe": "Subscribe",
  "@subscribe": {},

  "premiumFeatures": "Premium Features",
  "@premiumFeatures": {},

  "adFree": "Ad-Free Experience",
  "@adFree": {},

  "unlimitedAccess": "Unlimited Access",
  "@unlimitedAccess": {}
}
```

### Arabic (`lib/l10n/app_ar.arb`)
```json
{
  "@@locale": "ar",

  "appName": "{appName}",
  "@appName": {},

  "settings": "الإعدادات",
  "@settings": {},

  "language": "اللغة",
  "@language": {},

  "english": "English",
  "@english": {},

  "arabic": "العربية",
  "@arabic": {},

  "rateApp": "قيّم التطبيق",
  "@rateApp": {},

  "didYouLikeApp": "هل أعجبك التطبيق؟",
  "@didYouLikeApp": {},

  "yes": "نعم",
  "@yes": {},

  "iHaveSuggestion": "لديّ اقتراح",
  "@iHaveSuggestion": {},

  "submitFeedback": "إرسال الملاحظة",
  "@submitFeedback": {},

  "feedbackHint": "اكتب اقتراحك هنا...",
  "@feedbackHint": {},

  "feedbackSubmitted": "شكراً لملاحظتك!",
  "@feedbackSubmitted": {},

  "shareApp": "شارك التطبيق",
  "@shareApp": {},

  "shareSubject": "جرّب {appName}",
  "@shareSubject": {
    "placeholders": {
      "appName": { "type": "String" }
    }
  },

  "shareText": "جرّب {appName}! حمّله الآن: {storeLink}",
  "@shareText": {
    "placeholders": {
      "appName": { "type": "String" },
      "storeLink": { "type": "String" }
    }
  },

  "privacyPolicy": "سياسة الخصوصية",
  "@privacyPolicy": {},

  "termsOfUse": "شروط الاستخدام",
  "@termsOfUse": {},

  "iqraAcademy": "أكاديمية اقرأ وارتق",
  "@iqraAcademy": {},

  "developedBy": "تطوير شركة RoidNet",
  "@developedBy": {},

  "contactForDevelopment": "تواصل معنا عبر الواتساب لطلب تطوير تطبيق خاص بك",
  "@contactForDevelopment": {},

  "version": "الإصدار {version}",
  "@version": {
    "placeholders": {
      "version": { "type": "String" }
    }
  },

  "pressBackAgainToExit": "اضغط مرة أخرى للخروج",
  "@pressBackAgainToExit": {},

  "imageSavedToGallery": "تم الحفظ بنجاح! يرجى التوجه للألبوم لتعيينها كخلفية.",
  "@imageSavedToGallery": {},

  "retry": "إعادة المحاولة",
  "@retry": {},

  "loading": "جاري التحميل...",
  "@loading": {},

  "error": "حدث خطأ ما",
  "@error": {},

  "noInternet": "لا يوجد اتصال بالإنترنت",
  "@noInternet": {},

  "premium": "بريميوم",
  "@premium": {},

  "upgradeToPremium": "الترقية إلى بريميوم",
  "@upgradeToPremium": {},

  "restorePurchases": "استعادة المشتريات",
  "@restorePurchases": {},

  "subscribe": "اشترك",
  "@subscribe": {},

  "premiumFeatures": "ميزات بريميوم",
  "@premiumFeatures": {},

  "adFree": "تجربة بدون إعلانات",
  "@adFree": {},

  "unlimitedAccess": "وصول غير محدود",
  "@unlimitedAccess": {}
}
```

---

## STEP 3: APP-LEVEL LOCALIZATION SETUP

### MaterialApp Configuration
```dart
import 'package:flutter_gen/gen_l10n/app_localizations.dart';

class MyApp extends StatefulWidget {
  static void setLocale(BuildContext context, Locale locale) {
    context.findAncestorStateOfType<_MyAppState>()?.setLocale(locale);
  }

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  Locale _locale = const Locale('en');

  void setLocale(Locale locale) {
    setState(() => _locale = locale);
  }

  @override
  void initState() {
    super.initState();
    _loadSavedLocale();
  }

  Future<void> _loadSavedLocale() async {
    final prefs = await SharedPreferences.getInstance();
    final savedCode = prefs.getString('locale');
    if (savedCode != null) {
      setState(() => _locale = Locale(savedCode));
    } else {
      final deviceLocale = WidgetsBinding.instance.platformDispatcher.locale;
      if (deviceLocale.languageCode == 'ar') {
        setState(() => _locale = const Locale('ar'));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      locale: _locale,
      supportedLocales: AppLocalizations.supportedLocales,
      localizationsDelegates: AppLocalizations.localizationsDelegates,
      title: AppConfig.appNameEn,
      home: const SplashPage(),
    );
  }
}
```

---

## STEP 4: LANGUAGE SWITCHING

### Settings Page Language Tile
```dart
class LanguageTile extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    return ListTile(
      leading: const Icon(Icons.language),
      title: Text(l10n.language),
      trailing: DropdownButton<Locale>(
        value: Localizations.localeOf(context),
        underline: const SizedBox.shrink(),
        items: [
          DropdownMenuItem(
            value: const Locale('en'),
            child: Text(l10n.english),
          ),
          DropdownMenuItem(
            value: const Locale('ar'),
            child: Text(l10n.arabic),
          ),
        ],
        onChanged: (locale) async {
          if (locale != null) {
            final prefs = await SharedPreferences.getInstance();
            await prefs.setString('locale', locale.languageCode);
            MyApp.setLocale(context, locale);
          }
        },
      ),
    );
  }
}
```

---

## STEP 5: RTL SUPPORT

### Automatic RTL Handling
Flutter automatically handles RTL when locale is Arabic. However, ensure:

### 1. Use Directional Properties
```dart
// CORRECT - RTL aware
EdgeInsetsDirectional.only(start: 16, end: 16)
Margin EdgeInsetsDirectional.fromSTEB(16, 8, 16, 8)

// AVOID - Not RTL aware
EdgeInsets.only(left: 16, right: 16)
```

### 2. Use Start/End Instead of Left/Right
```dart
// CORRECT
CrossAxisAlignment.start
MainAxisAlignment.end
TextDirection.ltr  // For mixed content

// AVOID
CrossAxisAlignment.left
MainAxisAlignment.right
```

### 3. Use SliverAppBar / AppBar with automaticRTL
```dart
Scaffold(
  appBar: AppBar(
    // Flutter handles RTL automatically for AppBar
    leading: const Icon(Icons.arrow_back),
    title: Text(l10n.settings),
  ),
)
```

### 4. Row/Column Alignment
```dart
// For text that should always be LTR (e.g., URLs, numbers)
Directionality(
  textDirection: TextDirection.ltr,
  child: Text('https://roidnet.com/'),
)
```

### 5. Icons and Assets
```dart
// Some icons may need mirroring in RTL
Transform(
  alignment: Alignment.center,
  transform: Matrix4.rotationY(
    Directionality.of(context) == TextDirection.rtl ? pi : 0,
  ),
  child: const Icon(Icons.arrow_forward),
)
```

---

## STEP 6: LOCALIZATION BEST PRACTICES

### DO
- Use `AppLocalizations.of(context)!.key` for every user-visible string
- Add `@` metadata for each ARB key with description
- Use parameterized strings for dynamic content: `"Hello {name}"`
- Keep ARB files alphabetically sorted
- Test both LTR and RTL layouts
- Provide RTL-specific padding/margins using `EdgeInsetsDirectional`

### DO NOT
- Never hardcode strings in widget code
- Never use `Text('Settings')` directly - always use `Text(l10n.settings)`
- Never assume text direction is always LTR
- Never use `left`/`right` positioning - use `start`/`end`
- Never mix languages in the same ARB key

### Adding New Strings
1. Add to `app_en.arb` first (template file)
2. Add same key with Arabic translation to `app_ar.arb`
3. Run `flutter gen-l10n` to regenerate
4. Use `AppLocalizations.of(context)!.newKey` in code

---

## STEP 7: GENERATING LOCALIZATIONS

After modifying ARB files:
```bash
flutter gen-l10n
```

This generates `app_localizations.dart` and language-specific files in:
```
.dart_tool/flutter_gen/gen_l10n/
```

---

## SUPPORTED LOCALES SUMMARY

| Locale | Language | Direction | Default |
|--------|----------|-----------|---------|
| `en` | English | LTR | Yes |
| `ar` | العربية | RTL | No |

- App opens with device locale if supported, falls back to English
- User can change language from Settings
- Language preference persisted in SharedPreferences
- Full RTL layout support for Arabic

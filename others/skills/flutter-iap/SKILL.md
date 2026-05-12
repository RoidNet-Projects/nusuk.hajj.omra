---
name: flutter-iap
description: Set up in-app purchases and subscriptions for Flutter apps using native in_app_purchase or RevenueCat, with support for Android, iOS, and optional Huawei IAP.
license: MIT
metadata:
  type: flutter
  workflow: in-app-purchases
---

## What I do
- Configure in-app purchases and subscriptions
- Support native `in_app_purchase` and RevenueCat approaches
- Handle Android (Google Play Billing) + iOS (StoreKit) + optional Huawei IAP
- Implement retry logic, loading states, and error handling
- Set up iOS entitlements and capabilities

## When to use me
Use this when setting up or modifying subscriptions, in-app purchases, premium features, or payment-related functionality in a Flutter project.

---

## STEP 1: GATHER IAP INFORMATION

Ask the user:

1. **IAP Approach**: Native `in_app_purchase` or RevenueCat?
2. **Subscription/Product IDs - Android**: List all Google Play product IDs
3. **Subscription/Product IDs - iOS**: List all App Store product IDs
4. **Huawei IAP**: Is Huawei IAP supported for this project?
   - If yes: Huawei product IDs
   - If no: Skip Huawei IAP entirely
5. **Product types**: Which are auto-renewable subscriptions vs one-time purchases?
6. **Premium features**: What does the subscription unlock?

---

## STEP 2: NATIVE IN_APP_PURCHASE SETUP

### Dependencies
```yaml
dependencies:
  in_app_purchase: ^latest
  in_app_purchase_storekit: ^latest
  in_app_purchase_android: ^latest
```

### Initialize in main.dart
```dart
final InAppPurchase _iap = InAppPurchase.instance;

Future<void> initIAP() async {
  final available = await _iap.isAvailable();
  if (!available) {
    // Store not available - handle gracefully
    return;
  }
}
```

### IAP Config
```dart
class IAPConfig {
  static const List<String> subscriptionIdsAndroid = [
    '{SUBSCRIPTION_ID_1_ANDROID}',
    '{SUBSCRIPTION_ID_2_ANDROID}',
  ];

  static const List<String> subscriptionIdsIos = [
    '{SUBSCRIPTION_ID_1_IOS}',
    '{SUBSCRIPTION_ID_2_IOS}',
  ];

  static const List<String> oneTimePurchaseIdsAndroid = [
    '{PURCHASE_ID_1_ANDROID}',
  ];

  static const List<String> oneTimePurchaseIdsIos = [
    '{PURCHASE_ID_1_IOS}',
  ];

  static List<String> get subscriptionIds =>
      Platform.isIOS ? subscriptionIdsIos : subscriptionIdsAndroid;

  static List<String> get oneTimePurchaseIds =>
      Platform.isIOS ? oneTimePurchaseIdsIos : oneTimePurchaseIdsAndroid;

  static List<String> get allProductIds => [...subscriptionIds, ...oneTimePurchaseIds];
}
```

---

## STEP 3: RIVERPOD IMPLEMENTATION

### State Model
```dart
class IAPState {
  final bool isLoading;
  final bool isPremium;
  final List<ProductDetails>? products;
  final String? error;

  const IAPState({
    this.isLoading = false,
    this.isPremium = false,
    this.products,
    this.error,
  });

  IAPState copyWith({
    bool? isLoading,
    bool? isPremium,
    List<ProductDetails>? products,
    String? error,
  }) =>
      IAPState(
        isLoading: isLoading ?? this.isLoading,
        isPremium: isPremium ?? this.isPremium,
        products: products ?? this.products,
        error: error,
      );
}
```

### Notifier
```dart
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:in_app_purchase/in_app_purchase.dart';

class IAPNotifier extends Notifier<IAPState> {
  StreamSubscription<List<PurchaseDetails>>? _subscription;

  @override
  IAPState build() {
    ref.onDispose(() => _subscription?.cancel());
    _listenToPurchaseUpdates();
    return const IAPState();
  }

  Future<void> loadProducts() async {
    state = state.copyWith(isLoading: true, error: null);

    try {
      final iap = InAppPurchase.instance;
      final available = await iap.isAvailable();
      if (!available) {
        state = state.copyWith(isLoading: false, error: 'Store not available');
        return;
      }

      final response = await iap.queryProductDetails(
        IAPConfig.allProductIds.toSet(),
      );

      if (response.productDetails.isEmpty) {
        state = state.copyWith(isLoading: false, error: 'No products found');
        return;
      }

      final isPremium = await _checkPremiumStatus();
      state = state.copyWith(
        isLoading: false,
        products: response.productDetails.toList(),
        isPremium: isPremium,
      );
    } catch (e) {
      state = state.copyWith(isLoading: false, error: e.toString());
    }
  }

  Future<void> purchase(ProductDetails product) async {
    state = state.copyWith(isLoading: true);
    final iap = InAppPurchase.instance;
    final purchaseParam = PurchaseParam(productDetails: product);
    await iap.buyNonConsumable(purchaseParam: purchaseParam);
  }

  void _listenToPurchaseUpdates() {
    final iap = InAppPurchase.instance;
    _subscription = iap.purchaseStream.listen(
      (purchaseDetailsList) {
        for (final details in purchaseDetailsList) {
          _handlePurchase(details);
        }
      },
      onError: (error) {
        state = state.copyWith(isLoading: false, error: error.toString());
      },
    );
  }

  Future<void> _handlePurchase(PurchaseDetails details) async {
    switch (details.status) {
      case PurchaseStatus.purchased:
      case PurchaseStatus.restored:
        final valid = await _verifyPurchase(details);
        if (valid) {
          state = state.copyWith(isLoading: false, isPremium: true);
        }
        break;
      case PurchaseStatus.error:
        state = state.copyWith(
          isLoading: false,
          error: details.error?.message ?? 'Purchase failed',
        );
        break;
      case PurchaseStatus.canceled:
        state = state.copyWith(isLoading: false);
        break;
      case PurchaseStatus.pending:
        break;
    }

    if (details.pendingCompleteTransaction) {
      await InAppPurchase.instance.completePurchase(details);
    }
  }

  Future<bool> _verifyPurchase(PurchaseDetails details) async {
    return true;
  }

  Future<bool> _checkPremiumStatus() async {
    return false;
  }

  Future<void> restorePurchases() async {
    try {
      await InAppPurchase.instance.restorePurchases();
    } catch (e) {
      state = state.copyWith(error: e.toString());
    }
  }
}

final iapProvider = NotifierProvider<IAPNotifier, IAPState>(
  IAPNotifier.new,
);
```

---

## STEP 4: RETRY LOGIC

### Product Loading Retry (with Riverpod)
```dart
class IAPNotifier extends Notifier<IAPState> {
  int _retryCount = 0;
  static const int maxRetries = 3;

  // ... existing methods ...

  Future<void> loadProductsWithRetry() async {
    try {
      await loadProducts();
      _retryCount = 0;
    } catch (e) {
      if (_retryCount < maxRetries) {
        _retryCount++;
        await Future.delayed(Duration(seconds: _retryCount * 2));
        await loadProductsWithRetry();
      } else {
        state = state.copyWith(isLoading: false, error: e.toString());
      }
    }
  }
}
```

### UI Retry Button
When products fail to load, show a retry button:

```dart
Consumer(
  builder: (context, ref, child) {
    final iapState = ref.watch(iapProvider);
    if (iapState.error != null) {
      return Column(
        children: [
          Text(iapState.error!),
          ElevatedButton(
            onPressed: () => ref.read(iapProvider.notifier).loadProductsWithRetry(),
            child: Text(AppLocalizations.of(context)!.retry),
          ),
        ],
      );
    }
    // ... other states
  },
)
```

---

## STEP 5: REVENUECAT SETUP (Alternative)

### When to Use
Ask the user: "For this project, do you want to use RevenueCat or native in_app_purchase?"

### Dependencies
```yaml
dependencies:
  purchases_flutter: ^latest
```

### Initialize
```dart
import 'package:purchases_flutter/purchases_flutter.dart';

Future<void> initRevenueCat(String apiKey) async {
  await Purchases.configure(PurchasesConfiguration(apiKey));
}
```

### Entitlements Check
```dart
Future<bool> isPremium() async {
  final customerInfo = await Purchases.getCustomerInfo();
  return customerInfo.entitlements.all.isNotEmpty;
}
```

### Purchase Flow
```dart
Future<void> purchasePackage(Package package) async {
  try {
    final purchaserInfo = await Purchases.purchasePackage(package);
    if (purchaserInfo.entitlements.all.isNotEmpty) {
      // Premium unlocked
    }
  } on PlatformException catch (e) {
    // Handle error
  }
}
```

---

## STEP 6: IOS ENTITLEMENTS & CAPABILITIES

### Runner.entitlements
Create `ios/Runner/Runner.entitlements`:

```xml
<?xml version="1.0" encoding="UTF-8"?>
<!DOCTYPE plist PUBLIC "-//Apple//DTD PLIST 1.0//EN" "http://www.apple.com/DTDs/PropertyList-1.0.dtd">
<plist version="1.0">
<dict>
    <key>aps-environment</key>
    <string>production</string>
</dict>
</plist>
```

### Xcode Project Settings
Ensure in the iOS project (via `pbxproj` or Codemagic):
- `CODE_SIGN_ENTITLEMENTS = Runner/Runner.entitlements`
- In-App Purchase capability is enabled in App Store Connect
- StoreKit configuration file for testing (optional)

### App Store Connect Setup
- Create subscription group
- Add subscriptions with matching product IDs
- Set pricing
- Add localized display names and descriptions (EN + AR)

### Google Play Console Setup
- Create in-app products/subscriptions
- Match product IDs with iOS where possible (not required but cleaner)
- Set pricing per region

---

## STEP 7: HUAWEI IAP (Optional)

### Ask the user
"Does this app support Huawei IAP? If yes, provide the Huawei product IDs."

### Dependencies
```yaml
dependencies:
  huawei_iap: ^latest
```

### Setup
```dart
import 'package:huawei_iap/huawei_iap.dart';

Future<void> initHuaweiIAP() async {
  final isAvailable = await IapClient.isEnvReady();
  if (isAvailable) {
    // Huawei IAP is available
  }
}
```

### Product Query
```dart
Future<void> loadHuaweiProducts() async {
  final request = ProductInfoRequest(
    priceType: PriceType.inAppConsumable,
    productIds: ['huawei_product_id_1', 'huawei_product_id_2'],
  );
  final result = await IapClient.obtainProductInfo(request);
}
```

### Abstract IAP Provider
```dart
abstract class IAPProvider {
  Future<List<ProductDetails>> loadProducts();
  Future<void> purchase(String productId);
  Future<void> restore();
  Future<bool> isPremium();
}

class GoogleIAPProvider implements IAPProvider { /* ... */ }
class HuaweiIAPProvider implements IAPProvider { /* ... */ }
```

---

## STEP 8: PREMIUM GATING

### Approach
- Store premium status in `SharedPreferences` locally
- Verify with store on app launch
- Cache status to work offline
- Show premium UI (paywall) when user tries to access premium feature

### Premium Check Flow
```
App Launch → Check local cache → If premium, allow access
                                → If not, verify with store → Update cache
                                                         → If store says premium, allow
                                                         → If not, show paywall
```

### Paywall Best Practices
- Show clear value proposition
- Display all available plans
- Include "Restore Purchases" button
- Handle loading/error/purchase states
- Never block the user permanently - always allow dismiss

---

## STEP 9: TESTING

### iOS Testing
- Use StoreKit Configuration file in Xcode
- Test in Sandbox environment
- Test purchase, restore, subscription renewal, cancellation

### Android Testing
- Use Google Play Console license testing accounts
- Test with test cards (no real charges)
- Test purchase, restore, subscription lifecycle

### Huawei Testing
- Use Huawei sandbox testing accounts
- Test purchase flow on Huawei device or emulator

---

## IMPORTANT REMINDERS

1. ALWAYS call `completePurchase()` after handling a purchase
2. ALWAYS handle `PurchaseStatus.canceled` gracefully (return to loaded state)
3. NEVER leave `isLoading: true` after error or cancellation
4. ALWAYS provide a "Restore Purchases" button (required by Apple)
5. ALWAYS verify purchases server-side in production
6. ALWAYS handle network errors with retry logic
7. NEVER hardcode product IDs in notifier - use IAPConfig
8. Test subscription renewal, cancellation, and grace period scenarios

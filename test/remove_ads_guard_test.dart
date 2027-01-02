import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

void main() {
  test('remove-ads product id is identical in config and docs', () {
    final config =
        File('lib/core/config/iap_config.dart').readAsStringSync();
    expect(
      config,
      contains('com.roidnet.nusuk.hajj.omra.remove_ads_lifetime'),
    );
    expect(config, contains("entitlementId = 'pro'"));
    // Premium package is a separate, higher-priced product (2027-01-02).
    expect(
      config,
      contains('com.roidnet.nusuk.hajj.omra.premium_package_lifetime'),
    );
    expect(config, contains("premiumEntitlementId = 'premium'"));
    final service =
        File('lib/core/services/purchase_service.dart').readAsStringSync();
    // Package lock follows the premium entitlement, never remove-ads.
    expect(service, contains('packageOwned'));
    expect(service, contains('premiumAdsOffDays'));
  });

  test('no Arabic-Indic digits in purchase UI', () {
    final page = File(
      'lib/features/purchase/presentation/pages/remove_ads_page.dart',
    ).readAsStringSync();
    expect(RegExp(r'[٠-٩]').hasMatch(page), isFalse);
  });
}

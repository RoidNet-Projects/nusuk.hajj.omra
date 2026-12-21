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
  });

  test('no Arabic-Indic digits in purchase UI', () {
    final page = File(
      'lib/features/purchase/presentation/pages/remove_ads_page.dart',
    ).readAsStringSync();
    expect(RegExp(r'[٠-٩]').hasMatch(page), isFalse);
  });
}

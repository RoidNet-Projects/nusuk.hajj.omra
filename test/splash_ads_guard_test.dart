import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// Guards for the splash + ads fix (2.0.6), updated by the AdMob policy
// fix (2.0.7): policy overrides density, so the tab-switch interstitial
// and looser caps were removed; all five formats stay wired.
void main() {
  String read(String p) => File(p).readAsStringSync();

  test('app-open duplicate load guarded, triggers unchanged', () {
    final s = read('lib/core/services/ad_service.dart');
    expect(s, contains('_appOpenAd != null'));
    expect(s, contains('AdService.showAppOpenAdIfAvailable()'));
    expect(s, contains('Duration(seconds: 180)')); // interstitial cooldown (policy fix)
    expect(s, contains('Duration(seconds: 25)')); // app-open guard interval
  });

  test('rewarded wired for both unit types, opt-in entry on home', () {
    final s = read('lib/core/services/ad_service.dart');
    expect(s, contains('RewardedAd.load('));
    expect(s, contains('RewardedInterstitialAd.load(')); // iOS unit type
    expect(s, contains('onUserEarnedReward'));
    final home = read('lib/features/home/presentation/pages/home_page.dart');
    expect(home, contains('_RewardedDuaEntry'));
    expect(home, contains('NativeAdBlock()')); // native placement kept
  });

  test('iOS native factory registered as listTile with MediaView', () {
    final s = read('ios/Runner/AppDelegate.swift');
    expect(s, contains('registerNativeAdFactory'));
    expect(s, contains('factoryId: "listTile"'));
    expect(s, contains('MediaView()'));
    expect(read('lib/core/widgets/ads_widgets.dart'),
        contains("factoryId: 'listTile'"));
  });

  test('banner/native do not load without consent-ready SDK or for Pro', () {
    final s = read('lib/core/widgets/ads_widgets.dart');
    expect(s, contains('AdService.adMobReady'));
    expect(s, contains('AdService.adsRemoved'));
  });

  test('existing triggers and placements not reduced', () {
    final layout =
        read('lib/features/home/presentation/pages/main_layout.dart');
    expect(layout, isNot(contains('AdService.showInterstitial'))); // no tab-switch interstitial (policy fix)
    expect(layout, contains('BannerAdBlock()'));
    var natives = 0;
    for (final f in Directory('lib').listSync(recursive: true)) {
      if (f is File && f.path.endsWith('.dart')) {
        natives += 'NativeAdBlock('.allMatches(f.readAsStringSync()).length;
      }
    }
    expect(natives, greaterThanOrEqualTo(5)); // 4 placements + definition
  });

  test('android12 splash icon is padded inside the circular mask', () {
    // Padded source exists and pubspec points android_12 at it, so a
    // flutter_native_splash regeneration cannot restore the clipped
    // full-bleed icon.
    expect(File('assets/icons/icon_splash_android12.png').existsSync(), isTrue);
    final pub = read('pubspec.yaml');
    expect(pub, contains('image: "assets/icons/icon_splash_android12.png"'));
    expect(pub, contains('version: 2.0.8+1060'));
  });
}

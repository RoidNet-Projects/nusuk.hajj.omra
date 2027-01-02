import 'dart:io';
import 'package:flutter_test/flutter_test.dart';

// Guards for the AdMob "more ads than publisher content" / disguised ads /
// modified ad behaviour fix (2.0.7). Policy overrides density: these
// assertions fail CI if the risky placements/triggers return.
void main() {
  String read(String p) => File(p).readAsStringSync();

  test('no interstitial on tab switch; article trigger is capped', () {
    final layout =
        read('lib/features/home/presentation/pages/main_layout.dart');
    expect(layout, isNot(contains('AdService.showInterstitial')));
    expect(layout, contains('BannerAdBlock()')); // banner kept
    final detail =
        read('lib/features/home/presentation/pages/article_detail_page.dart');
    expect(detail, contains('contentLength: widget.article.content.length'));
    final s = read('lib/core/services/ad_service.dart');
    expect(s, contains('Duration(seconds: 75)'));
    expect(s, contains('_maxInterstitialsPerSession = 10'));
    expect(s, contains('_minGapAfterFullScreenDismiss'));
    expect(s, contains('Duration(seconds: 45)')); // gap after fullscreen dismiss
    expect(detail, contains('_maybeShowExitInterstitial'));
    expect(detail, isNot(contains('Future.delayed')));
    expect(s, contains('contentLength < 400')); // thin content: no full-screen
    expect(s, contains('_minSessionAgeBeforeInterstitial'));
  });

  test('app-open capped: 5min interval, 6/session, real absence only', () {
    final s = read('lib/core/services/ad_service.dart');
    expect(s, contains('Duration(minutes: 5)'));
    expect(s, contains('_maxAppOpenAdsPerSession = 6'));
    expect(s, contains('_minBackgroundBeforeAppOpenAd'));
    expect(s, contains('AppLifecycleState.paused'));
  });

  test('native ads labelled on every platform, CTA not app-green', () {
    final w = read('lib/core/widgets/ads_widgets.dart');
    expect(w, contains('إعلان · Ad'));
    expect(w, contains('this.height = 340'));
    final ios = read('ios/Runner/AppDelegate.swift');
    // MediaView must clear Google's 120x120 minimum (72dp Android /
    // 90pt iOS drew a too-small/demonetization warning in proof logs).
    expect(ios, contains('greaterThanOrEqualToConstant: 140'));
    expect(ios, contains('badge.text = "إعلان · Ad"'));
    expect(ios, contains('MediaView()'));
    final xml = read('android/app/src/main/res/layout/native_ad_layout.xml');
    expect(xml, contains('android:layout_height="140dp"'));
    expect(xml, contains('إعلان / Ad'));
    expect(xml, isNot(contains('#008451'))); // app primary colour
    expect(xml, contains('MediaView'));
  });

  test('list/article native density bounded by content', () {
    for (final p in [
      'lib/features/home/presentation/pages/articles_list_page.dart',
      'lib/features/home/presentation/pages/sub_categories_page.dart',
    ]) {
      final t = read(p);
      expect(t, contains('(i + 1) % 5 == 0'), reason: p);
      expect(t, contains('length >= 6'), reason: p);
    }
    final detail =
        read('lib/features/home/presentation/pages/article_detail_page.dart');
    expect(detail, contains('charsSinceAd >= 1000'));
    expect(detail, contains('adsInserted < 3'));
    expect(detail, contains('ScrollEndNotification'));
  });

  test('home: publisher content before promo/native; promo labelled', () {
    final home = read('lib/features/home/presentation/pages/home_page.dart');
    final categories = home.indexOf('CategoriesGrid()');
    final slider = home.indexOf('CloudflareBannerSlider(items: items)');
    final quick = home.indexOf('QuickServices()');
    final native = home.indexOf('NativeAdBlock()');
    expect(categories, lessThan(slider));
    expect(quick, lessThan(native));
    expect(
        read('lib/features/home/presentation/widgets/cloudflare_banner_slider.dart'),
        contains('إعلان · Ad'));
    expect(
        read('lib/features/home/presentation/widgets/affiliate_services_block.dart'),
        contains('إعلان · Ad'));
  });

  test('all five formats still wired; version bumped', () {
    final s = read('lib/core/services/ad_service.dart');
    expect(s, contains('InterstitialAd.load('));
    expect(s, contains('AppOpenAd.load('));
    expect(s, contains('RewardedAd.load('));
    expect(read('pubspec.yaml'), contains('version: 2.0.22+1074'));
  });

  test('single banner: shell only, no page-level double banner', () {
    for (final p in [
      'lib/features/exploration/presentation/pages/exploration_page.dart',
      'lib/features/home/presentation/pages/currency_page.dart',
      'lib/features/live_stream/presentation/pages/live_stream_page.dart',
    ]) {
      expect(read(p), isNot(contains('BannerAdBlock()')), reason: p);
    }
  });

  test('revenue breaks are completions only, never navigation spam', () {
    final reasons = <String, String>{
      'lib/features/home/presentation/pages/article_detail_page.dart':
          'article_read_complete',
      'lib/features/home/presentation/pages/currency_page.dart':
          'currency_conversion_complete',
      'lib/features/exploration/presentation/pages/exploration_page.dart':
          'exploration_complete',
      'lib/features/live_stream/presentation/pages/live_stream_page.dart':
          'live_watch_complete',
      'lib/features/tasbih/presentation/pages/tasbih_page.dart':
          'tasbih_set_complete',
    };
    reasons.forEach((path, reason) {
      expect(read(path), contains(reason), reason: path);
    });
    final s = read('lib/core/services/ad_service.dart');
    expect(s, contains('_scheduleInterstitialPreload'));
    expect(s, contains('_isShowingFullScreenAd'));
    expect(s, isNot(contains('_minIntervalBetweenInterstitials = Duration(seconds: 45)')));
  });

  test('ads-max ceiling: adaptive banner, favourites native, dwell floors', () {
    final w = read('lib/core/widgets/ads_widgets.dart');
    expect(w, contains('getCurrentOrientationAnchoredAdaptiveBannerAdSize'));
    expect(w, contains('إعلان · Ad'));
    final fav =
        read('lib/features/home/presentation/pages/favorites_page.dart');
    expect(fav, contains('NativeAdBlock()'));
    expect(fav, contains('favoriteArticles.length >= 6'));
    expect(
        read('lib/features/exploration/presentation/pages/exploration_page.dart'),
        contains('Duration(seconds: 35)'));
    expect(
        read('lib/features/live_stream/presentation/pages/live_stream_page.dart'),
        contains('Duration(seconds: 45)'));
    final s = read('lib/core/services/ad_service.dart');
    // Never back to the restricted pattern.
    expect(s, isNot(contains('_minIntervalBetweenInterstitials = Duration(seconds: 45)')));
  });
}

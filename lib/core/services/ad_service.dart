import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hms;
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import 'package:connectivity_plus/connectivity_plus.dart';
import '../config/ad_config.dart';

class AdService {
  static const _channel = MethodChannel('com.roidnet/platform_detect');

  static bool _hasGms = true;
  static bool _hasHms = false;
  static bool _isInitialized = false;

  // AdMob Ads
  static InterstitialAd? _adMobInterstitial;
  static bool _isAdMobInterstitialLoading = false;

  // HMS Ads
  static hms.InterstitialAd? _hmsInterstitial;

  static bool get useHms => !_hasGms && _hasHms;

  static Future<void> init() async {
    if (_isInitialized) return;

    if (Platform.isAndroid) {
      try {
        // In a real app, you'd use a platform channel or a package to detect GMS/HMS
        // For now, we'll assume GMS is available unless we detect HMS
        // _hasGms = await _channel.invokeMethod('hasGms') ?? true;
        // _hasHms = await _channel.invokeMethod('hasHms') ?? false;
      } catch (e) {
        debugPrint('Platform detection error: $e');
      }
    }

    if (Platform.isIOS) {
      final status = await AppTrackingTransparency.trackingAuthorizationStatus;
      if (status == TrackingStatus.notDetermined) {
        await AppTrackingTransparency.requestTrackingAuthorization();
      }
    }

    if (useHms) {
      await hms.HwAds.init();
      _preloadHmsAds();
    } else {
      await MobileAds.instance.initialize();
      _preloadAdMobAds();
    }

    _isInitialized = true;
  }

  static void _preloadAdMobAds() {
    _loadAdMobInterstitial();
  }

  static void _loadAdMobInterstitial() {
    if (_isAdMobInterstitialLoading || _adMobInterstitial != null) return;
    _isAdMobInterstitialLoading = true;

    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _adMobInterstitial = ad;
          _isAdMobInterstitialLoading = false;
          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _adMobInterstitial = null;
              _loadAdMobInterstitial();
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _adMobInterstitial = null;
              _loadAdMobInterstitial();
            },
          );
        },
        onAdFailedToLoad: (error) {
          _isAdMobInterstitialLoading = false;
          debugPrint('AdMob Interstitial failed to load: $error');
        },
      ),
    );
  }

  static void _preloadHmsAds() {
    _loadHmsInterstitial();
  }

  static void _loadHmsInterstitial() {
    _hmsInterstitial = hms.InterstitialAd(
      adSlotId: AdConfig.petalInterstitialId,
    );
    _hmsInterstitial!.setAdListener = (hms.AdEvent event, {int? errorCode}) {
      if (event == hms.AdEvent.closed) {
        _hmsInterstitial?.destroy();
        _hmsInterstitial = null;
        _loadHmsInterstitial();
      }
    };
    _hmsInterstitial?.loadAd();
  }

  static Future<void> showInterstitial() async {
    if (useHms) {
      if (await _hmsInterstitial?.isLoaded() ?? false) {
        await _hmsInterstitial?.show();
      }
    } else {
      if (_adMobInterstitial != null) {
        await _adMobInterstitial?.show();
      }
    }
  }
}

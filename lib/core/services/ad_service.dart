import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hms;
import 'package:app_tracking_transparency/app_tracking_transparency.dart';
import '../config/ad_config.dart';

class AdService {
  static const _channel = MethodChannel('com.roidnet/platform_detect');
  static bool _hasGms = true;
  static bool _hasHms = false;
  static bool _isInitialized = false;

  // AdMob Ads
  static InterstitialAd? _adMobInterstitial;
  static bool _isAdMobInterstitialLoading = false;
  static NativeAd? _adMobNative;
  static bool _isAdMobNativeLoading = false;

  // HMS Ads
  static hms.InterstitialAd? _hmsInterstitial;
  static hms.NativeAd? _hmsNative;

  static bool get useHms => !_hasGms && _hasHms;

  // Global settings
  static bool _adsEnabled = true;
  static void setAdsEnabled(bool enabled) {
    _adsEnabled = enabled;
  }

  static Future<void> init() async {
    if (_isInitialized) return;

    if (Platform.isAndroid) {
      try {
        _hasGms = await _channel.invokeMethod('hasGms') ?? true;
        _hasHms = await _channel.invokeMethod('hasHms') ?? false;
        debugPrint('Platform detection: GMS=$_hasGms, HMS=$_hasHms');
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
    _loadAdMobNative();
  }

  static void _loadAdMobInterstitial() {
    if (!_adsEnabled || _isAdMobInterstitialLoading || _adMobInterstitial != null) return;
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

  static void _loadAdMobNative() {
    if (!_adsEnabled || _isAdMobNativeLoading || _adMobNative != null) return;
    _isAdMobNativeLoading = true;

    _adMobNative = NativeAd(
      adUnitId: AdConfig.nativeAdUnitId,
      factoryId: 'listTile', // Ensure you have this native ad factory on Android/iOS
      request: const AdRequest(),
      listener: NativeAdListener(
        onAdLoaded: (ad) {
          _isAdMobNativeLoading = false;
          debugPrint('AdMob Native loaded');
        },
        onAdFailedToLoad: (ad, error) {
          _isAdMobNativeLoading = false;
          ad.dispose();
          _adMobNative = null;
          debugPrint('AdMob Native failed to load: $error');
        },
      ),
    )..load();
  }

  static void _preloadHmsAds() {
    _loadHmsInterstitial();
    _loadHmsNative();
  }

  static void _loadHmsInterstitial() {
    if (!_adsEnabled) return;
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

  static void _loadHmsNative() {
    if (!_adsEnabled) return;
    _hmsNative = hms.NativeAd(
      adSlotId: AdConfig.petalNativeId,
      controller: hms.NativeAdController(),
    );
    _hmsNative?.loadAd();
  }

  static Future<void> showInterstitial() async {
    if (!_adsEnabled) return;
    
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

  static NativeAd? getAdMobNative() => _adMobNative;
  static hms.NativeAd? getHmsNative() => _hmsNative;
}

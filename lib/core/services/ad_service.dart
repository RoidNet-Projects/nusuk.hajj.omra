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

  static bool _hasGms = false;
  static bool _hasHms = false;
  static bool _isInitialized = false;
  static bool _isInitializing = false;
  static final Completer<void> _initCompleter = Completer<void>();
  static StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Global settings
  static bool _adsEnabled = true;
  static void setAdsEnabled(bool enabled) {
    _adsEnabled = enabled;
    if (enabled && _isInitialized) {
      _preloadAds();
    }
  }

  // ── GMS Ads (AdMob) ──
  static InterstitialAd? _adMobInterstitial;
  static bool _isAdMobInterstitialLoading = false;

  // ── HMS Ads (Petal) ──
  static hms.InterstitialAd? _hmsInterstitial;

  // ── Interstitial Frequency Control ──
  static DateTime? _lastInterstitialShown;
  static const Duration _minIntervalBetweenInterstitials = Duration(seconds: 30);
  static int _interstitialShowCount = 0;

  static bool get useHms => !_hasGms && _hasHms;
  static bool get adsEnabled => _adsEnabled;

  static Future<void> init() async {
    if (_isInitialized) return;
    if (_isInitializing) return _initCompleter.future;
    _isInitializing = true;

    // 1. Detect platform services
    if (Platform.isAndroid) {
      try {
        _hasGms = await _channel.invokeMethod('hasGms') ?? false;
        _hasHms = await _channel.invokeMethod('hasHms') ?? false;
      } catch (e) {
        debugPrint('Platform detection error: $e');
      }
    } else if (Platform.isIOS) {
      _hasGms = true;
    }

    debugPrint('AdService: hasGms=$_hasGms, hasHms=$_hasHms, useHms=$useHms');

    // 2. Request ATT on iOS (with a delay to ensure the app is fully loaded and active)
    if (Platform.isIOS) {
      // Delay requesting ATT to ensure the app is in an active state on launch
      await Future.delayed(const Duration(milliseconds: 1500));
      try {
        final status = await AppTrackingTransparency.trackingAuthorizationStatus;
        if (status == TrackingStatus.notDetermined) {
          await AppTrackingTransparency.requestTrackingAuthorization();
        }
      } catch (e) {
        debugPrint('AdService: Error requesting App Tracking Transparency: $e');
      }
    }

    // 3. Initialize SDKs
    if (useHms) {
      await hms.HwAds.init();
      if (_adsEnabled) _preloadHmsAds();
    } else {
      await MobileAds.instance.initialize();
      if (_adsEnabled) _preloadAdMobAds();
    }

    // 4. Listen for connectivity changes to retry loading
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        if (_adsEnabled) {
          debugPrint('AdService: Internet restored, retrying to load ads...');
          _preloadAds();
        }
      }
    });

    _isInitialized = true;
    if (!_initCompleter.isCompleted) _initCompleter.complete();
  }

  static Future<void> waitUntilInitialized() => _initCompleter.future;

  static void _preloadAds() {
    if (!_adsEnabled) return;
    if (useHms) {
      _preloadHmsAds();
    } else {
      _preloadAdMobAds();
    }
  }

  // ── AdMob Preloading ──
  static void _preloadAdMobAds() {
    _loadAdMobInterstitial();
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

  // ── HMS Preloading ──
  static void _preloadHmsAds() {
    _loadHmsInterstitial();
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
      } else if (event == hms.AdEvent.failed) {
        debugPrint('HMS Interstitial failed: $errorCode');
      }
    };
    _hmsInterstitial?.loadAd();
  }

  // ── Public Show Methods ──
  static Future<void> showInterstitial() async {
    if (!_adsEnabled) return;

    // Check cooldown
    if (_lastInterstitialShown != null) {
      final elapsed = DateTime.now().difference(_lastInterstitialShown!);
      if (elapsed < _minIntervalBetweenInterstitials) {
        debugPrint('AdService: Interstitial skipped (cooldown: ${_minIntervalBetweenInterstitials.inSeconds - elapsed.inSeconds}s remaining)');
        return;
      }
    }

    bool shown = false;

    if (useHms) {
      if (await _hmsInterstitial?.isLoaded() ?? false) {
        await _hmsInterstitial?.show();
        shown = true;
      }
    } else {
      if (_adMobInterstitial != null) {
        await _adMobInterstitial?.show();
        shown = true;
      }
    }

    if (shown) {
      _lastInterstitialShown = DateTime.now();
      _interstitialShowCount++;
      debugPrint('AdService: Interstitial shown (total: $_interstitialShowCount)');
    }
  }

  static void dispose() {
    _connectivitySubscription?.cancel();
  }
}

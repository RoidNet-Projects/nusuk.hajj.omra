import 'dart:async';
import 'dart:io';
import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hms;
import 'package:connectivity_plus/connectivity_plus.dart';
import '../config/ad_config.dart';

class AdService {
  static const _channel = MethodChannel('com.roidnet/platform_detect');

  static bool _hasGms = false;
  static bool _hasHms = false;
  static bool _isInitialized = false;
  static bool _isInitializing = false;
  static bool _adMobInitialized = false;
  static final Completer<void> _initCompleter = Completer<void>();
  static StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Global settings
  static bool _adsEnabled = true;
  static bool _adsRemoved = false;

  /// Remove-ads purchase: stops every ad format at once.
  static void setAdsRemoved(bool removed) {
    _adsRemoved = removed;
    if (removed) {
      _interstitialPreloadTimer?.cancel();
      _interstitialRetryTimer?.cancel();
      _adMobInterstitial?.dispose();
      _adMobInterstitial = null;
      _appOpenAd?.dispose();
      _appOpenAd = null;
      _rewardedAd?.dispose();
      _rewardedAd = null;
      _rewardedInterstitialAd?.dispose();
      _rewardedInterstitialAd = null;
      _hmsInterstitial?.destroy();
      _hmsInterstitial = null;
    }
  }

  static bool get adsRemoved => _adsRemoved;

  static void setAdsEnabled(bool enabled) {
    _adsEnabled = enabled && !_adsRemoved;
    if (_adsEnabled && _isInitialized) {
      _preloadAds();
    }
  }

  // ── GMS Ads (AdMob) ──
  static InterstitialAd? _adMobInterstitial;
  static bool _isAdMobInterstitialLoading = false;
  static int _interstitialRetryCount = 0;
  static Timer? _interstitialRetryTimer;
  static const int _maxInterstitialRetries = 5;

  // ── App Open Ads (AdMob) ──
  static AppOpenAd? _appOpenAd;
  static bool _isAppOpenAdLoading = false;
  static DateTime? _appOpenLoadTime;
  static bool _isShowingAppOpenAd = false;
  static _AdLifecycleObserver? _adLifecycleObserver;

  // ── Rewarded Ads (AdMob) ──
  // Android unit is a rewarded unit; the iOS unit was created in AdMob as
  // rewarded-interstitial, so iOS must load RewardedInterstitialAd.
  // Loading the wrong class (or nothing, as before) means zero requests.
  static RewardedAd? _rewardedAd;
  static RewardedInterstitialAd? _rewardedInterstitialAd;
  static bool _isRewardedLoading = false;
  static bool get rewardedReady =>
      _rewardedAd != null || _rewardedInterstitialAd != null;

  // ── HMS Ads (Petal) ──
  static hms.InterstitialAd? _hmsInterstitial;
  static int _hmsInterstitialRetryCount = 0;
  static const int _maxHmsInterstitialRetries = 5;

  // ── Interstitial Frequency Control ──
  // Maximum safe ceiling (2.0.17, Muhammad's order): natural completion
  // breaks only (never tab switches, launch, app exit, Quran, premium or
  // purchase flows), at most one interstitial every 75 seconds and 10 per
  // session, and never within 45 seconds of another full-screen ad being
  // dismissed (no stacking/back-to-back full-screen ads). The restricted
  // pre-policy build used every tab switch/article open with a 45-second
  // cooldown and no session cap; 75s + completion-only triggers + cap
  // stays well clear of that pattern while roughly doubling the 2.0.16
  // ceiling (120s / 6 per session).
  static DateTime? _lastInterstitialShown;
  static DateTime? _lastFullScreenAdDismissedTime;
  static const Duration _minIntervalBetweenInterstitials = Duration(seconds: 75);
  static const Duration _minGapAfterFullScreenDismiss = Duration(seconds: 45);
  static final DateTime _sessionStart = DateTime.now();
  static const Duration _minSessionAgeBeforeInterstitial = Duration(seconds: 30);
  // App-open: at most once per 5 minutes, at most 6 per session, and only
  // after a real absence (>=30s in background), never on cold start, never
  // on a brief return from a share sheet / browser / ad click-through, and
  // never within 30s of another full-screen ad being dismissed.
  static const Duration _minIntervalBetweenAppOpenAds = Duration(minutes: 5);
  static const int _maxAppOpenAdsPerSession = 6;
  static int _appOpenShowCount = 0;
  static const Duration _minBackgroundBeforeAppOpenAd = Duration(seconds: 30);
  static DateTime? _lastAppOpenShown;
  static DateTime? _backgroundedAt;
  static const Duration _minIntervalBeforeAppOpenAd = Duration(seconds: 30);
  static int _interstitialShowCount = 0;
  static const int _maxInterstitialsPerSession = 10;
  static bool _isShowingFullScreenAd = false;
  static Timer? _interstitialPreloadTimer;

  static bool get useHms => !_hasGms && _hasHms;
  static bool get adsEnabled => _adsEnabled && !_adsRemoved;
  static bool get isInitialized => _isInitialized;

  /// True only when the AdMob SDK really initialized (consent granted).
  /// Banner/native/rewarded must not load before this: those loads can
  /// never show, they only waste requests. Gating on this cannot reduce
  /// legitimate shows.
  static bool get adMobReady => _adMobInitialized;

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
    // No App Tracking Transparency prompt: this app requests
    // non-personalised ads only, so there is nothing to ask to track.

    // 3. GDPR Consent Flow for Google Mobile Ads
    if (!useHms) {
      final completer = Completer<void>();
      final params = ConsentRequestParameters();
      
      ConsentInformation.instance.requestConsentInfoUpdate(
        params,
        () async {
          try {
            if (await ConsentInformation.instance.isConsentFormAvailable()) {
              ConsentForm.loadAndShowConsentFormIfRequired((formError) {
                if (formError != null) {
                  debugPrint('AdService: Consent form error: ${formError.message}');
                }
                completer.complete();
              });
            } else {
              completer.complete();
            }
          } catch (e) {
            debugPrint('AdService: Error during consent form check: $e');
            completer.complete();
          }
        },
        (FormError error) {
          debugPrint('AdService: Consent update failed: ${error.message}');
          completer.complete();
        },
      );
      
      await completer.future;
    }

    // 4. Initialize SDKs
    if (useHms) {
      await hms.HwAds.init();
      if (_adsEnabled) _preloadHmsAds();
    } else {
      final canRequestAds = await ConsentInformation.instance.canRequestAds();
      if (canRequestAds) {
        try {
          await MobileAds.instance.initialize();
          _adMobInitialized = true;
          if (_adsEnabled) _preloadAdMobAds();
        } catch (e) {
          debugPrint('AdService: Error initializing MobileAds: $e');
        }
      } else {
        debugPrint('AdService: Consent not granted, skipping AdMob initialization.');
      }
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

    // 5. Register App Lifecycle Observer for App Open Ads
    if (!useHms && _adLifecycleObserver == null) {
      _adLifecycleObserver = _AdLifecycleObserver();
      WidgetsBinding.instance.addObserver(_adLifecycleObserver!);
    }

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
    if (AdConfig.enableInterstitialAds) _scheduleInterstitialPreload();
    if (AdConfig.enableAppOpenAds) _loadAppOpenAd();
    if (AdConfig.enableRewardedAds) _loadRewardedAd();
  }

  // Do not burn an interstitial request at cold start: no natural break
  // can occur in the first 30 seconds. Load shortly before eligibility,
  // and after a dismissal reload near the end of the 75-second cooldown
  // instead of immediately. This raises the show rate of each request.
  static void _scheduleInterstitialPreload({Duration? delay}) {
    if (!_adsEnabled || _adsRemoved || _adMobInterstitial != null ||
        _isAdMobInterstitialLoading) {
      return;
    }
    final sessionAge = DateTime.now().difference(_sessionStart);
    final untilEligible = _minSessionAgeBeforeInterstitial - sessionAge;
    final wait = delay ??
        (untilEligible > const Duration(seconds: 10)
            ? untilEligible - const Duration(seconds: 10)
            : Duration.zero);
    _interstitialPreloadTimer?.cancel();
    if (wait <= Duration.zero) {
      _loadAdMobInterstitial();
    } else {
      _interstitialPreloadTimer = Timer(wait, _loadAdMobInterstitial);
    }
  }

  static void _loadAdMobInterstitial() {
    if (!_adMobInitialized || !_adsEnabled || _isAdMobInterstitialLoading || _adMobInterstitial != null) return;
    _isAdMobInterstitialLoading = true;

    InterstitialAd.load(
      adUnitId: AdConfig.interstitialAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _adMobInterstitial = ad;
          _isAdMobInterstitialLoading = false;
          _interstitialRetryCount = 0; // Reset retry count on success
          debugPrint('AdService: Interstitial loaded successfully');

          ad.fullScreenContentCallback = FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              debugPrint('AdService: Interstitial dismissed');
              _isShowingFullScreenAd = false;
              _lastFullScreenAdDismissedTime = DateTime.now();
              ad.dispose();
              _adMobInterstitial = null;
              _scheduleInterstitialPreload(
                  delay: const Duration(seconds: 45));
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              debugPrint('AdService: Interstitial failed to show: $error');
              _isShowingFullScreenAd = false;
              ad.dispose();
              _adMobInterstitial = null;
              _scheduleInterstitialPreload(
                  delay: const Duration(seconds: 20));
            },
            onAdImpression: (ad) {
              debugPrint('AdService: Interstitial impression recorded');
            },
          );
        },
        onAdFailedToLoad: (error) {
          _isAdMobInterstitialLoading = false;
          _interstitialRetryCount++;

          if (_interstitialRetryCount <= _maxInterstitialRetries) {
            // Exponential backoff: 2s, 4s, 8s, 16s, 32s
            final delay = Duration(seconds: 2 << (_interstitialRetryCount - 1));
            debugPrint('AdService: Interstitial load failed (attempt $_interstitialRetryCount/$_maxInterstitialRetries), retrying in ${delay.inSeconds}s: $error');
            _interstitialRetryTimer?.cancel();
            _interstitialRetryTimer = Timer(delay, () {
              _loadAdMobInterstitial();
            });
          } else {
            debugPrint('AdService: Interstitial max retries reached, giving up: $error');
          }
        },
      ),
    );
  }

  // ── HMS Preloading ──
  static void _preloadHmsAds() {
    if (AdConfig.enableInterstitialAds) _loadHmsInterstitial();
  }

  static void _loadHmsInterstitial() {
    if (!_adsEnabled) return;
    _hmsInterstitial = hms.InterstitialAd(
      adSlotId: AdConfig.petalInterstitialId,
    );
    _hmsInterstitial!.setAdListener = (hms.AdEvent event, {int? errorCode}) {
      if (event == hms.AdEvent.closed) {
        _isShowingFullScreenAd = false;
        _lastFullScreenAdDismissedTime = DateTime.now();
        _hmsInterstitial?.destroy();
        _hmsInterstitial = null;
        _loadHmsInterstitial();
      } else if (event == hms.AdEvent.failed) {
        _isShowingFullScreenAd = false;
        _hmsInterstitialRetryCount++;
        if (_hmsInterstitialRetryCount <= _maxHmsInterstitialRetries) {
          final delay = Duration(seconds: 2 << (_hmsInterstitialRetryCount - 1));
          debugPrint('AdService: HMS Interstitial failed (attempt $_hmsInterstitialRetryCount), retrying in ${delay.inSeconds}s');
          Timer(delay, () => _loadHmsInterstitial());
        } else {
          debugPrint('AdService: HMS Interstitial max retries reached: $errorCode');
        }
      } else if (event == hms.AdEvent.loaded) {
        _hmsInterstitialRetryCount = 0;
      }
    };
    _hmsInterstitial?.loadAd();
  }

  // ── Public Show Methods ──
  static Future<void> showInterstitial({
    int contentLength = 0,
    String reason = 'natural_break',
  }) async {
    if (!_adsEnabled || _adsRemoved || !AdConfig.enableInterstitialAds) {
      return;
    }
    if (_isShowingFullScreenAd || _isShowingAppOpenAd) return;
    if (_interstitialShowCount >= _maxInterstitialsPerSession) return;
    // Thin content never gets a full-screen ad in front of it.
    if (contentLength > 0 && contentLength < 400) return;
    if (DateTime.now().difference(_sessionStart) <
        _minSessionAgeBeforeInterstitial) {
      return;
    }

    // Check cooldown
    if (_lastInterstitialShown != null) {
      final elapsed = DateTime.now().difference(_lastInterstitialShown!);
      if (elapsed < _minIntervalBetweenInterstitials) {
        debugPrint('AdService: Interstitial skipped (cooldown: ${_minIntervalBetweenInterstitials.inSeconds - elapsed.inSeconds}s remaining)');
        return;
      }
    }

    // Never stack full-screen ads: keep a real content gap after any
    // interstitial / app-open / rewarded dismissal.
    if (_lastFullScreenAdDismissedTime != null &&
        DateTime.now().difference(_lastFullScreenAdDismissedTime!) <
            _minGapAfterFullScreenDismiss) {
      return;
    }

    // Make sure we're initialized
    if (!_isInitialized) {
      debugPrint('AdService: Not initialized, skipping interstitial');
      return;
    }

    bool shown = false;
    _isShowingFullScreenAd = true;
    try {
      if (useHms) {
        if (await _hmsInterstitial?.isLoaded() ?? false) {
          await _hmsInterstitial?.show();
          shown = true;
        }
      } else if (_adMobInterstitial != null) {
        await _adMobInterstitial?.show();
        shown = true;
      }
    } catch (e) {
      debugPrint('AdService: Interstitial show error: $e');
    }
    if (!shown) _isShowingFullScreenAd = false;

    if (shown) {
      _lastInterstitialShown = DateTime.now();
      _interstitialShowCount++;
      debugPrint(
          'AdService: Interstitial shown reason=$reason '
          '(total: $_interstitialShowCount)');
    } else {
      _scheduleInterstitialPreload();
    }
  }

  // ── App Open Ad Logic ──
  static void _loadAppOpenAd() {
    if (!_adMobInitialized || !_adsEnabled || _isAppOpenAdLoading || _appOpenAd != null || _isShowingAppOpenAd || useHms) return;
    _isAppOpenAdLoading = true;

    AppOpenAd.load(
      adUnitId: AdConfig.appOpenAdUnitId,
      request: const AdRequest(nonPersonalizedAds: true),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          debugPrint('AdService: AppOpenAd loaded');
          _appOpenLoadTime = DateTime.now();
          _appOpenAd = ad;
          _isAppOpenAdLoading = false;
        },
        onAdFailedToLoad: (error) {
          debugPrint('AdService: AppOpenAd failed to load: $error');
          _isAppOpenAdLoading = false;
        },
      ),
    );
  }

  static void showAppOpenAdIfAvailable() {
    debugPrint('AdService: AppOpenAd check enabled=$_adsEnabled '
        'removed=$_adsRemoved loaded=${_appOpenAd != null} '
        'showing=$_isShowingAppOpenAd fullScreen=$_isShowingFullScreenAd '
        'backgroundedAt=$_backgroundedAt count=$_appOpenShowCount');
    if (!_adsEnabled || _adsRemoved || !AdConfig.enableAppOpenAds || useHms || _appOpenAd == null || _isShowingAppOpenAd || _isShowingFullScreenAd) return;

    if (_appOpenShowCount >= _maxAppOpenAdsPerSession) return;
    final now = DateTime.now();
    if (_lastAppOpenShown != null &&
        now.difference(_lastAppOpenShown!) < _minIntervalBetweenAppOpenAds) {
      return;
    }
    if (_backgroundedAt == null ||
        now.difference(_backgroundedAt!) < _minBackgroundBeforeAppOpenAd) {
      return;
    }

    // Guard against showing App Open Ad right after any Interstitial/AppOpen Ad was dismissed
    if (_lastFullScreenAdDismissedTime != null &&
        now.difference(_lastFullScreenAdDismissedTime!) < _minIntervalBeforeAppOpenAd) {
      debugPrint('AdService: AppOpenAd suppressed because a full screen ad was recently dismissed.');
      return;
    }

    // Check if ad expired (AdMob App Open ads expire after 4 hours)
    if (_appOpenLoadTime != null && now.difference(_appOpenLoadTime!) > const Duration(hours: 4)) {
      debugPrint('AdService: AppOpenAd expired, reloading...');
      _appOpenAd?.dispose();
      _appOpenAd = null;
      _loadAppOpenAd();
      return;
    }

    _isShowingAppOpenAd = true;
    _isShowingFullScreenAd = true;
    _lastAppOpenShown = now;
    _appOpenShowCount++;
    _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        debugPrint('AdService: AppOpenAd dismissed');
        _isShowingAppOpenAd = false;
        _isShowingFullScreenAd = false;
        _lastFullScreenAdDismissedTime = DateTime.now();
        ad.dispose();
        _appOpenAd = null;
        _loadAppOpenAd(); // Load next ad
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        debugPrint('AdService: AppOpenAd failed to show: $error');
        _isShowingAppOpenAd = false;
        _isShowingFullScreenAd = false;
        ad.dispose();
        _appOpenAd = null;
        _loadAppOpenAd();
      },
    );

    debugPrint('AdService: AppOpenAd shown (total: $_appOpenShowCount)');
    _appOpenAd!.show();
  }

  // ── Rewarded Ad Logic (opt-in entry only; replaces nothing) ──
  static void _loadRewardedAd() {
    if (!_adMobInitialized || !_adsEnabled || _adsRemoved || useHms) return;
    if (_isRewardedLoading || rewardedReady) return;
    _isRewardedLoading = true;
    const request = AdRequest(nonPersonalizedAds: true);
    if (Platform.isIOS) {
      RewardedInterstitialAd.load(
        adUnitId: AdConfig.rewardedAdUnitId,
        request: request,
        rewardedInterstitialAdLoadCallback: RewardedInterstitialAdLoadCallback(
          onAdLoaded: (ad) {
            debugPrint('AdService: RewardedInterstitial loaded');
            _rewardedInterstitialAd = ad;
            _isRewardedLoading = false;
          },
          onAdFailedToLoad: (error) {
            debugPrint('AdService: RewardedInterstitial failed to load: $error');
            _isRewardedLoading = false;
          },
        ),
      );
    } else {
      RewardedAd.load(
        adUnitId: AdConfig.rewardedAdUnitId,
        request: request,
        rewardedAdLoadCallback: RewardedAdLoadCallback(
          onAdLoaded: (ad) {
            debugPrint('AdService: Rewarded loaded');
            _rewardedAd = ad;
            _isRewardedLoading = false;
          },
          onAdFailedToLoad: (error) {
            debugPrint('AdService: Rewarded failed to load: $error');
            _isRewardedLoading = false;
          },
        ),
      );
    }
  }

  /// Shows the opt-in rewarded ad. [onReward] runs only when the user
  /// earns the reward. Returns false when no ad is ready yet (a load is
  /// kicked off so the next tap can show).
  static bool showRewardedAd({required void Function() onReward}) {
    if (!_adsEnabled || _adsRemoved || !AdConfig.enableRewardedAds || useHms ||
        _isShowingFullScreenAd || _isShowingAppOpenAd) {
      return false;
    }
    void dismissed() {
      _isShowingFullScreenAd = false;
      _lastFullScreenAdDismissedTime = DateTime.now();
      _loadRewardedAd();
    }
    if (_rewardedAd != null) {
      _isShowingFullScreenAd = true;
      final ad = _rewardedAd!;
      _rewardedAd = null;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) { ad.dispose(); dismissed(); },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('AdService: Rewarded failed to show: $error');
          ad.dispose(); dismissed();
        },
        onAdImpression: (ad) => debugPrint('AdService: Rewarded impression'),
      );
      ad.show(onUserEarnedReward: (ad, reward) {
        debugPrint('AdService: Rewarded earned ${reward.amount} ${reward.type}');
        onReward();
      });
      return true;
    }
    if (_rewardedInterstitialAd != null) {
      _isShowingFullScreenAd = true;
      final ad = _rewardedInterstitialAd!;
      _rewardedInterstitialAd = null;
      ad.fullScreenContentCallback = FullScreenContentCallback(
        onAdDismissedFullScreenContent: (ad) { ad.dispose(); dismissed(); },
        onAdFailedToShowFullScreenContent: (ad, error) {
          debugPrint('AdService: RewardedInterstitial failed to show: $error');
          ad.dispose(); dismissed();
        },
        onAdImpression: (ad) =>
            debugPrint('AdService: RewardedInterstitial impression'),
      );
      ad.show(onUserEarnedReward: (ad, reward) {
        debugPrint('AdService: Rewarded earned ${reward.amount} ${reward.type}');
        onReward();
      });
      return true;
    }
    _loadRewardedAd();
    return false;
  }

  static void dispose() {
    if (_adLifecycleObserver != null) {
      WidgetsBinding.instance.removeObserver(_adLifecycleObserver!);
    }
    _connectivitySubscription?.cancel();
    _interstitialRetryTimer?.cancel();
    _interstitialPreloadTimer?.cancel();
    _adMobInterstitial?.dispose();
    _appOpenAd?.dispose();
    _rewardedAd?.dispose();
    _rewardedInterstitialAd?.dispose();
    _hmsInterstitial?.destroy();
  }
}

class _AdLifecycleObserver extends WidgetsBindingObserver {
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    debugPrint('AdService: lifecycle $state');
    // Only 'paused' marks leaving: 'hidden' also fires on the way back
    // (paused -> hidden -> inactive -> resumed) and overwriting the
    // timestamp there made every absence look ~1s, so the app-open ad
    // could never pass the >=30s absence gate.
    if (state == AppLifecycleState.paused) {
      AdService._backgroundedAt ??= DateTime.now();
    } else if (state == AppLifecycleState.resumed) {
      AdService.showAppOpenAdIfAvailable();
      AdService._backgroundedAt = null;
    }
  }
}

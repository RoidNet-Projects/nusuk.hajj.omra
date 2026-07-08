import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart' as admob;
import 'package:huawei_ads/huawei_ads.dart' as hms;
import 'package:connectivity_plus/connectivity_plus.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'dart:async';
import '../services/ad_service.dart';
import '../config/ad_config.dart';
import '../theme/app_colors.dart';
import '../providers/ads_provider.dart';

// ──────────────────────────────────────────────────────────
//  BannerAdBlock – Anchored Adaptive Banner with auto-refresh
// ──────────────────────────────────────────────────────────

class BannerAdBlock extends ConsumerStatefulWidget {
  final double? height; // Optional override; auto-calculated if null
  const BannerAdBlock({super.key, this.height});

  @override
  ConsumerState<BannerAdBlock> createState() => _BannerAdBlockState();
}

class _BannerAdBlockState extends ConsumerState<BannerAdBlock>
    with WidgetsBindingObserver {
  admob.BannerAd? _adMobBanner;
  bool _isAdMobLoaded = false;
  bool _adMobFailed = false;
  int _adMobRetryCount = 0;
  static const int _maxRetries = 5;
  Timer? _retryTimer;

  hms.BannerViewController? _hmsBannerController;
  bool _isHmsLoaded = false;
  bool _hmsFailed = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  // Track the actual adaptive banner height
  double _adaptiveHeight = 60;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _initAndLoad();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((r) => r != ConnectivityResult.none)) {
        if (_adMobFailed || _hmsFailed) {
          if (mounted) {
            setState(() {
              _adMobFailed = false;
              _hmsFailed = false;
            });
            _loadAd();
          }
        }
      }
    });
  }

  Future<void> _initAndLoad() async {
    try {
      await AdService.waitUntilInitialized();
      if (mounted) _loadAd();
    } catch (e) {
      debugPrint('BannerAdBlock: Init error: $e');
    }
  }

  void _loadAd() {
    if (AdService.useHms) {
      _loadHmsBanner();
    } else {
      _loadAdMobBanner();
    }
  }

  // ── AdMob Adaptive Banner ──
  Future<void> _loadAdMobBanner() async {
    if (!mounted) return;

    // Dispose old banner before creating new one
    _adMobBanner?.dispose();
    _adMobBanner = null;
    _isAdMobLoaded = false;

    try {
      // Get the anchored adaptive size for current screen width
      final screenWidth = MediaQuery.of(context).size.width.truncate();
      final adaptiveSize =
          await admob.AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(screenWidth);

      if (!mounted) return;

      _adMobBanner = admob.BannerAd(
        adUnitId: AdConfig.bannerAdUnitId,
        size: adaptiveSize ?? admob.AdSize.banner,
        request: const admob.AdRequest(),
        listener: admob.BannerAdListener(
          onAdLoaded: (ad) {
            debugPrint('BannerAdBlock: AdMob Banner loaded');
            _adMobRetryCount = 0;
            // Track the actual loaded size for proper widget sizing
            final loadedHeight = (ad as admob.BannerAd).size.height.toDouble();
            if (mounted) {
              setState(() {
                _isAdMobLoaded = true;
                _adMobFailed = false;
                _adaptiveHeight = loadedHeight;
              });
            }
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('BannerAdBlock: AdMob Banner failed: $error');
            ad.dispose();
            _adMobBanner = null;
            _adMobRetryCount++;
            if (mounted) {
              if (_adMobRetryCount <= _maxRetries) {
                // Exponential backoff retry
                final delay = Duration(seconds: 2 << (_adMobRetryCount - 1));
                debugPrint('BannerAdBlock: Retry $_adMobRetryCount/$_maxRetries in ${delay.inSeconds}s');
                _retryTimer?.cancel();
                _retryTimer = Timer(delay, () {
                  if (mounted && !_isAdMobLoaded) _loadAdMobBanner();
                });
              } else {
                setState(() {
                  _isAdMobLoaded = false;
                  _adMobFailed = true;
                });
              }
            }
          },
          // Auto-refresh: When ad is closed/impression ends, the AdMob SDK
          // handles auto-refresh if enabled in AdMob console.
          // We listen to onAdOpened/onAdClosed for analytics only.
          onAdOpened: (ad) {
            debugPrint('BannerAdBlock: Ad opened');
          },
          onAdClosed: (ad) {
            debugPrint('BannerAdBlock: Ad closed');
          },
          onAdImpression: (ad) {
            debugPrint('BannerAdBlock: Ad impression');
          },
        ),
      );
      _adMobBanner!.load();
    } catch (e) {
      debugPrint('BannerAdBlock: Error loading AdMob banner: $e');
      if (mounted) {
        setState(() => _adMobFailed = true);
      }
    }
  }

  // ── HMS Banner ──
  void _loadHmsBanner() {
    _hmsBannerController = hms.BannerViewController(
      listener: (hms.AdEvent event, {int? errorCode}) {
        if (event == hms.AdEvent.loaded) {
          if (mounted) {
            setState(() {
              _isHmsLoaded = true;
              _hmsFailed = false;
            });
          }
        } else if (event == hms.AdEvent.failed) {
          if (mounted) setState(() => _hmsFailed = true);
          debugPrint('BannerAdBlock: HMS Banner failed: $errorCode');
        }
      },
    );
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Reload banner when app comes back to foreground for fresh ad
    if (state == AppLifecycleState.resumed && mounted && !_adMobFailed) {
      if (!AdService.useHms && _isAdMobLoaded) {
        // Banner auto-refresh is handled by AdMob SDK if configured
        // But if the banner somehow got disposed, we reload
        debugPrint('BannerAdBlock: App resumed, banner alive');
      }
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _connectivitySubscription?.cancel();
    _retryTimer?.cancel();
    _adMobBanner?.dispose();
    // HMS BannerViewController cleanup is automatic
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adsEnabled = ref.watch(adsEnabledProvider);
    if (!adsEnabled) return const SizedBox.shrink();

    final displayHeight = widget.height ?? _adaptiveHeight;

    if (AdService.useHms) {
      if (_hmsFailed || !_isHmsLoaded) return const SizedBox.shrink();
      return Container(
        alignment: Alignment.center,
        width: double.infinity,
        height: displayHeight,
        child: hms.BannerView(
          adSlotId: AdConfig.petalBannerId,
          size: hms.BannerAdSize.s320x50,
          controller: _hmsBannerController,
        ),
      );
    } else {
      if (_adMobFailed || !_isAdMobLoaded || _adMobBanner == null) {
        return const SizedBox.shrink();
      }
      return SafeArea(
        top: false,
        bottom: false,
        child: Container(
          alignment: Alignment.center,
          width: double.infinity,
          height: displayHeight,
          child: admob.AdWidget(ad: _adMobBanner!),
        ),
      );
    }
  }
}

// ──────────────────────────────────────────────────────────
//  NativeAdBlock – Native Ad with retry & lifecycle management
// ──────────────────────────────────────────────────────────

class NativeAdBlock extends ConsumerStatefulWidget {
  final double height;
  final VoidCallback? onAdLoaded;
  final VoidCallback? onAdFailed;

  const NativeAdBlock({
    super.key,
    this.height = 300,
    this.onAdLoaded,
    this.onAdFailed,
  });

  @override
  ConsumerState<NativeAdBlock> createState() => _NativeAdBlockState();
}

class _NativeAdBlockState extends ConsumerState<NativeAdBlock> {
  admob.NativeAd? _adMobNative;
  bool _isAdMobLoaded = false;
  bool _adMobFailed = false;
  bool _isLoading = false;
  int _retryCount = 0;
  static const int _maxRetries = 3;
  Timer? _retryTimer;

  hms.NativeAdController? _hmsNativeController;
  bool _isHmsLoaded = false;
  bool _hmsFailed = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _loadAd();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        if ((_adMobFailed || _hmsFailed) && !_isLoading) {
          if (mounted) {
            setState(() {
              _adMobFailed = false;
              _hmsFailed = false;
            });
            _loadAd();
          }
        }
      }
    });
  }

  Future<void> _loadAd() async {
    if (_isLoading || _isAdMobLoaded || _isHmsLoaded) return;
    _isLoading = true;

    try {
      await AdService.waitUntilInitialized();
      if (!mounted) return;
      if (AdService.useHms) {
        _loadHmsNative();
      } else {
        _loadAdMobNative();
      }
    } catch (e) {
      debugPrint('NativeAdBlock: Error during load: $e');
    } finally {
      if (mounted) setState(() => _isLoading = false);
    }
  }

  void _loadAdMobNative() {
    try {
      _adMobNative?.dispose();
      _adMobNative = null;
      _isAdMobLoaded = false;

      _adMobNative = admob.NativeAd(
        adUnitId: AdConfig.nativeAdUnitId,
        factoryId: 'listTile',
        request: const admob.AdRequest(),
        listener: admob.NativeAdListener(
          onAdLoaded: (ad) {
            debugPrint('NativeAdBlock: AdMob Native loaded successfully');
            _retryCount = 0;
            if (mounted) {
              setState(() => _isAdMobLoaded = true);
              widget.onAdLoaded?.call();
            }
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('NativeAdBlock: AdMob Native failed to load: $error');
            ad.dispose();
            _adMobNative = null;
            _retryCount++;
            if (mounted) {
              if (_retryCount <= _maxRetries) {
                final delay = Duration(seconds: 2 << (_retryCount - 1));
                debugPrint('NativeAdBlock: Retry $_retryCount/$_maxRetries in ${delay.inSeconds}s');
                _retryTimer?.cancel();
                _retryTimer = Timer(delay, () {
                  if (mounted && !_isAdMobLoaded) {
                    _isLoading = false;
                    _loadAd();
                  }
                });
              } else {
                setState(() {
                  _isAdMobLoaded = false;
                  _adMobFailed = true;
                });
                widget.onAdFailed?.call();
              }
            }
          },
          onAdOpened: (ad) {
            debugPrint('NativeAdBlock: Ad opened');
          },
          onAdClosed: (ad) {
            debugPrint('NativeAdBlock: Ad closed');
          },
          onAdImpression: (ad) {
            debugPrint('NativeAdBlock: Ad impression');
          },
        ),
      );
      _adMobNative!.load();
    } catch (e) {
      debugPrint('NativeAdBlock: AdMob load error: $e');
    }
  }

  void _loadHmsNative() {
    _hmsNativeController = hms.NativeAdController(
      listener: (hms.AdEvent event, {int? errorCode}) {
        if (event == hms.AdEvent.loaded) {
          debugPrint('NativeAdBlock: HMS Native loaded');
          if (mounted) {
            setState(() => _isHmsLoaded = true);
            widget.onAdLoaded?.call();
          }
        } else if (event == hms.AdEvent.failed) {
          debugPrint('NativeAdBlock: HMS Native failed: $errorCode');
          if (mounted) {
            setState(() => _hmsFailed = true);
            widget.onAdFailed?.call();
          }
        }
      },
    );
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _retryTimer?.cancel();
    _adMobNative?.dispose();
    _hmsNativeController?.destroy();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adsEnabled = ref.watch(adsEnabledProvider);
    if (!adsEnabled) return const SizedBox.shrink();

    bool isLoaded = AdService.useHms ? _isHmsLoaded : _isAdMobLoaded;
    bool hasFailed = AdService.useHms ? _hmsFailed : _adMobFailed;

    if (hasFailed || !isLoaded || _isLoading) {
      return const SizedBox.shrink();
    }

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey.shade100, // خلفية رمادية مميزة بوضوح لتفادي التشابه مع بطاقات التطبيق البيضاء
        borderRadius: BorderRadius.circular(4), // حواف حادة لتميزه عن الحواف الدائرية الكبيرة لبطاقات التطبيق
        border: Border.all(color: Colors.grey.shade400, width: 1.5), // إطار داكن ومميز لتحديد منطقة الإعلان
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min, // ليأخذ المساحة المطلوبة فقط
        children: [
          // شريط إعلان (Ad Badge) مميز وواضح بلون خلفية داكن
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
            color: Colors.grey.shade300,
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                  decoration: BoxDecoration(
                    color: Colors.amber.shade700,
                    borderRadius: BorderRadius.circular(2),
                  ),
                  child: const Text(
                    'Ad',
                    style: TextStyle(
                      fontSize: 10,
                      fontWeight: FontWeight.bold,
                      color: Colors.white,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                const Text(
                  'إعلان ممول / Sponsored Advertisement',
                  style: TextStyle(
                    fontSize: 11,
                    color: Colors.black87,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
          // الإعلان نفسه
          SizedBox(
            height: widget.height,
            child: Padding(
              padding: const EdgeInsets.all(8.0),
              child: AdService.useHms
                  ? hms.NativeAd(
                      adSlotId: AdConfig.petalNativeId,
                      controller: _hmsNativeController,
                      type: hms.NativeAdType.banner,
                    )
                  : admob.AdWidget(ad: _adMobNative!),
            ),
          ),
        ],
      ),
    );
  }
}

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

class BannerAdBlock extends ConsumerStatefulWidget {
  final double height;
  const BannerAdBlock({super.key, this.height = 50});

  @override
  ConsumerState<BannerAdBlock> createState() => _BannerAdBlockState();
}

class _BannerAdBlockState extends ConsumerState<BannerAdBlock> {
  admob.BannerAd? _adMobBanner;
  bool _isAdMobLoaded = false;
  bool _adMobFailed = false;

  hms.BannerViewController? _hmsBannerController;
  bool _isHmsLoaded = false;
  bool _hmsFailed = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _loadAd();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        if (_adMobFailed || _hmsFailed || (!_isAdMobLoaded && !AdService.useHms)) {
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

  void _loadAd() {
    if (AdService.useHms) {
      _loadHmsBanner();
    } else {
      _loadAdMobBanner();
    }
  }

  void _loadAdMobBanner() {
    try {
      _adMobBanner = admob.BannerAd(
        adUnitId: AdConfig.bannerAdUnitId,
        size: admob.AdSize.banner,
        request: const admob.AdRequest(),
        listener: admob.BannerAdListener(
          onAdLoaded: (ad) {
            if (mounted) setState(() => _isAdMobLoaded = true);
          },
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            if (mounted) {
              setState(() {
                _isAdMobLoaded = false;
                _adMobFailed = true;
                _adMobBanner = null;
              });
            }
            debugPrint('AdMob Banner failed: $error');
          },
        ),
      );
      _adMobBanner!.load();
    } catch (e) {
      debugPrint('BannerAdBlock: Error loading AdMob banner: $e');
    }
  }

  void _loadHmsBanner() {
    _hmsBannerController = hms.BannerViewController(
      listener: (hms.AdEvent event, {int? errorCode}) {
        if (event == hms.AdEvent.loaded) {
          if (mounted) setState(() => _isHmsLoaded = true);
        } else if (event == hms.AdEvent.failed) {
          if (mounted) setState(() => _hmsFailed = true);
          debugPrint('HMS Banner failed: $errorCode');
        }
      },
    );
  }

  @override
  void dispose() {
    _connectivitySubscription?.cancel();
    _adMobBanner?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adsEnabled = ref.watch(adsEnabledProvider);
    if (!adsEnabled) return const SizedBox.shrink();

    if (AdService.useHms) {
      if (_hmsFailed || !_isHmsLoaded) return const SizedBox.shrink();
      return Container(
        alignment: Alignment.center,
        width: double.infinity,
        height: widget.height,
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
      return Container(
        alignment: Alignment.center,
        width: double.infinity,
        height: widget.height,
        child: admob.AdWidget(ad: _adMobBanner!),
      );
    }
  }
}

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

  hms.NativeAdController? _hmsNativeController;
  bool _isHmsLoaded = false;
  bool _hmsFailed = false;
  bool _isLoading = false;
  StreamSubscription<List<ConnectivityResult>>? _connectivitySubscription;

  @override
  void initState() {
    super.initState();
    _loadAd();
    _connectivitySubscription = Connectivity().onConnectivityChanged.listen((results) {
      if (results.any((result) => result != ConnectivityResult.none)) {
        if (_adMobFailed || _hmsFailed || (!_isAdMobLoaded && !AdService.useHms)) {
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
      _adMobNative = admob.NativeAd(
        adUnitId: AdConfig.nativeAdUnitId,
        factoryId: 'listTile',
        request: const admob.AdRequest(),
        listener: admob.NativeAdListener(
          onAdLoaded: (ad) {
            debugPrint('NativeAdBlock: AdMob Native loaded successfully');
            if (mounted) {
              setState(() => _isAdMobLoaded = true);
              widget.onAdLoaded?.call();
            }
          },
          onAdFailedToLoad: (ad, error) {
            debugPrint('NativeAdBlock: AdMob Native failed to load: $error');
            ad.dispose();
            if (mounted) {
              setState(() {
                _isAdMobLoaded = false;
                _adMobFailed = true;
                _adMobNative = null;
              });
              widget.onAdFailed?.call();
            }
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
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      height: widget.height,
      clipBehavior: Clip.antiAlias,
      child: AdService.useHms
          ? hms.NativeAd(
              adSlotId: AdConfig.petalNativeId,
              controller: _hmsNativeController,
              type: hms.NativeAdType.banner,
            )
          : admob.AdWidget(ad: _adMobNative!),
    );
  }
}

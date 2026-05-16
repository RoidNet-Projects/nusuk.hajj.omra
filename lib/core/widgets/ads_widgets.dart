import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import 'package:huawei_ads/huawei_ads.dart' as hms;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/ad_service.dart';
import '../config/ad_config.dart';
import '../theme/app_colors.dart';
import '../providers/ads_provider.dart';

class BannerAdBlock extends ConsumerStatefulWidget {
  const BannerAdBlock({super.key});

  @override
  ConsumerState<BannerAdBlock> createState() => _BannerAdBlockState();
}

class _BannerAdBlockState extends ConsumerState<BannerAdBlock> {
  BannerAd? _adMobBanner;
  hms.BannerAd? _hmsBanner;
  bool _isLoaded = false;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    if (!AdService.useHms) {
      _adMobBanner = BannerAd(
        adUnitId: AdConfig.bannerAdUnitId,
        size: AdSize.banner,
        request: const AdRequest(),
        listener: BannerAdListener(
          onAdLoaded: (ad) => setState(() => _isLoaded = true),
          onAdFailedToLoad: (ad, error) {
            ad.dispose();
            debugPrint('AdMob Banner failed: $error');
          },
        ),
      )..load();
    } else {
      _hmsBanner = hms.BannerAd(
        adSlotId: AdConfig.petalBannerId,
        size: hms.BannerAdSize.s320x50,
        adListener: hms.AdListener(
          onAdLoaded: () => setState(() => _isLoaded = true),
          onAdFailedToLoad: (errorCode) => debugPrint('HMS Banner failed: $errorCode'),
        ),
      )..loadAd();
    }
  }

  @override
  void dispose() {
    _adMobBanner?.dispose();
    _hmsBanner?.destroy();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final adsEnabled = ref.watch(adsEnabledProvider);
    if (!adsEnabled || !_isLoaded) return const SizedBox.shrink();

    return Container(
      alignment: Alignment.center,
      width: double.infinity,
      height: 50,
      child: AdService.useHms
          ? hms.AdWidget(ad: _hmsBanner!)
          : AdWidget(ad: _adMobBanner!),
    );
  }
}

class NativeAdBlock extends ConsumerStatefulWidget {
  const NativeAdBlock({super.key});

  @override
  ConsumerState<NativeAdBlock> createState() => _NativeAdBlockState();
}

class _NativeAdBlockState extends ConsumerState<NativeAdBlock> {
  bool _isLoaded = false;
  NativeAd? _adMobNative;
  hms.NativeAd? _hmsNative;

  @override
  void initState() {
    super.initState();
    _loadAd();
  }

  void _loadAd() {
    // Try to get preloaded ad first
    if (AdService.useHms) {
      _hmsNative = AdService.getHmsNative();
      if (_hmsNative != null) {
        setState(() => _isLoaded = true);
      } else {
        _hmsNative = hms.NativeAd(
          adSlotId: AdConfig.petalNativeId,
          controller: hms.NativeAdController(),
          adListener: hms.AdListener(
            onAdLoaded: () => setState(() => _isLoaded = true),
          ),
        )..loadAd();
      }
    } else {
      _adMobNative = AdService.getAdMobNative();
      if (_adMobNative != null) {
        setState(() => _isLoaded = true);
      } else {
        _adMobNative = NativeAd(
          adUnitId: AdConfig.nativeAdUnitId,
          factoryId: 'listTile',
          request: const AdRequest(),
          listener: NativeAdListener(
            onAdLoaded: (ad) => setState(() => _isLoaded = true),
            onAdFailedToLoad: (ad, error) {
              ad.dispose();
            },
          ),
        )..load();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final adsEnabled = ref.watch(adsEnabledProvider);
    if (!adsEnabled || !_isLoaded) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      padding: const EdgeInsets.all(8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(15),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      height: 100, // Adjust based on your native ad template
      child: AdService.useHms
          ? hms.NativeAdWidget(ad: _hmsNative!)
          : AdWidget(ad: _adMobNative!),
    );
  }
}

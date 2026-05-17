import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart'; // For custom hit testing
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/utils/rating_utils.dart';
import '../providers/slider_provider.dart';
import '../widgets/currency_exchange_block.dart';
import '../widgets/live_broadcast_block.dart';
import '../../../../core/widgets/ads_widgets.dart';
import '../widgets/cloudflare_banner_slider.dart';

// Modular Widgets
import '../widgets/categories_grid.dart';
import '../widgets/tasbih_banner.dart';
import '../widgets/quick_services.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final ScrollController _scrollController = ScrollController();
  bool _isNativeAdLoaded = false;

  // Calculate the ads height dynamically based on the state
  double get _adsHeight {
    double height = 0.0;

    // 1. Slider Height:
    final sliderAsync = ref.read(sliderProvider);
    final hasSlider = sliderAsync.maybeWhen(
      data: (items) => items.isNotEmpty,
      orElse: () => false,
    );
    if (hasSlider) {
      height += 160.0; // 140 height + 20 vertical padding (fromLTRB(16, 10, 16, 10))
    }

    // 2. Native Ad Height:
    if (_isNativeAdLoaded) {
      height += 316.0; // 300 height + 16 vertical margin (margin: symmetric(..., vertical: 8))
    }

    return height;
  }

  @override
  void initState() {
    super.initState();
    _checkAndRequestReview();
  }

  Future<void> _checkAndRequestReview() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      int openCount = prefs.getInt('app_open_count') ?? 0;
      openCount++;
      await prefs.setInt('app_open_count', openCount);

      // Best practice: prompt after a few opens
      if (openCount == 3 || openCount == 10 || openCount == 25) {
        if (mounted) {
          RatingUtils.showRatingDialog(context);
        }
      }
    } catch (e) {
      // Ignore errors to not disrupt user experience
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precache the background image to prevent flicker/lag on first load
    precacheImage(AssetImage(AppAssets.islamicBg), context);
    precacheImage(AssetImage(AppAssets.sabah), context);
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sliderAsync = ref.watch(sliderProvider);
    final currentAdsHeight = _adsHeight; // Capture current height for hit testing

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppConfig.appNameAr),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Global Background Pattern
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),

          // 2. Premium 3D Parallax Background Ads Layer (Renders in background)
          Positioned(
            top: 0,
            left: 0,
            right: 0,
            child: AnimatedBuilder(
              animation: _scrollController,
              builder: (context, child) {
                double scrollOffset = 0.0;
                if (_scrollController.hasClients) {
                  scrollOffset = _scrollController.offset;
                }
                // Translate background ads upwards at 50% of scroll speed
                double yOffset = 0.0;
                if (scrollOffset > 0) {
                  yOffset = -scrollOffset * 0.5;
                }
                return Transform.translate(
                  offset: Offset(0, yOffset),
                  child: child,
                );
              },
              child: _buildBackgroundAds(sliderAsync),
            ),
          ),

          // 3. Foreground Scrollable Interface (Renders in foreground)
          // Wrapped in _PassThroughHitTest to allow clicks to pass through the transparent spacer!
          Positioned.fill(
            child: _PassThroughHitTest(
              passThroughHeight: currentAdsHeight,
              child: CustomScrollView(
                controller: _scrollController,
                physics: const AlwaysScrollableScrollPhysics(),
                slivers: [
                  // A transparent spacer that perfectly mirrors the background ads height
                  SliverToBoxAdapter(
                    child: SizedBox(height: currentAdsHeight),
                  ),

                  // Main Content with solid background that slides over the ads
                  SliverToBoxAdapter(
                    child: Container(
                      width: double.infinity,
                      decoration: const BoxDecoration(
                        color: AppColors.background,
                        borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                      ),
                      child: const Column(
                        children: [
                          SizedBox(height: 10),
                          CategoriesGrid(),
                          SizedBox(height: 16),
                          TasbihBanner(),
                          SizedBox(height: 16),
                          LiveBroadcastBlock(),
                          SizedBox(height: 16),
                          QuickServices(),
                          SizedBox(height: 16),
                          CurrencyExchangeBlock(),
                          SizedBox(height: 40),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildBackgroundAds(AsyncValue<List<SliderItem>> sliderAsync) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        sliderAsync.when(
          data: (items) => items.isEmpty
              ? const SizedBox.shrink()
              : Padding(
                  padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                  child: CloudflareBannerSlider(items: items),
                ),
          loading: () => const SizedBox.shrink(),
          error: (e, s) => const SizedBox.shrink(),
        ),
        NativeAdBlock(
          onAdLoaded: () {
            if (mounted) {
              setState(() {
                _isNativeAdLoaded = true;
              });
            }
          },
          onAdFailed: () {
            if (mounted) {
              setState(() {
                _isNativeAdLoaded = false;
              });
            }
          },
        ),
      ],
    );
  }
}

// Custom widget to allow hit testing to pass through a specified height from the top
class _PassThroughHitTest extends SingleChildRenderObjectWidget {
  final double passThroughHeight;

  const _PassThroughHitTest({
    required Widget child,
    required this.passThroughHeight,
  }) : super(child: child);

  @override
  RenderPassThroughHitTest createRenderObject(BuildContext context) {
    return RenderPassThroughHitTest(passThroughHeight: passThroughHeight);
  }

  @override
  void updateRenderObject(BuildContext context, RenderPassThroughHitTest renderObject) {
    renderObject.passThroughHeight = passThroughHeight;
  }
}

class RenderPassThroughHitTest extends RenderProxyBox {
  double passThroughHeight;

  RenderPassThroughHitTest({required this.passThroughHeight});

  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) {
    // If the hit position is within the transparent ads area, pass through!
    if (position.dy < passThroughHeight) {
      return false;
    }
    return super.hitTest(result, position: position);
  }
}

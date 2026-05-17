import 'package:flutter/material.dart';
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
  double _adsHeight = 0.0;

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

          // 2. Premium 3D Parallax Background Ads Layer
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
                // Translate the background ads upwards at 50% of the scroll speed
                // only when scrolling up (positive offset) to create a beautiful 3D depth effect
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

          // 3. Foreground Scrollable Interface
          Positioned.fill(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // A transparent spacer that perfectly mirrors the background ads height
                SliverToBoxAdapter(
                  child: SizedBox(height: _adsHeight),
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
        ],
      ),
    );
  }

  Widget _buildBackgroundAds(AsyncValue<List<SliderItem>> sliderAsync) {
    return _BackgroundAdsHeader(
      onHeightChanged: (height) {
        if (mounted) {
          setState(() {
            _adsHeight = height;
          });
        }
      },
      child: Column(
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
          const NativeAdBlock(),
        ],
      ),
    );
  }
}

class _BackgroundAdsHeader extends StatefulWidget {
  final Widget child;
  final Function(double height) onHeightChanged;

  const _BackgroundAdsHeader({
    required this.child,
    required this.onHeightChanged,
  });

  @override
  State<_BackgroundAdsHeader> createState() => _BackgroundAdsHeaderState();
}

class _BackgroundAdsHeaderState extends State<_BackgroundAdsHeader> {
  final GlobalKey _key = GlobalKey();
  double _currentHeight = 0.0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeight());
  }

  void _measureHeight() {
    if (!mounted) return;
    final context = _key.currentContext;
    if (context != null) {
      final renderBox = context.findRenderObject() as RenderBox?;
      if (renderBox != null) {
        final height = renderBox.size.height;
        if (height != _currentHeight) {
          _currentHeight = height;
          widget.onHeightChanged(height);
        }
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    WidgetsBinding.instance.addPostFrameCallback((_) => _measureHeight());
    return Container(
      key: _key,
      child: widget.child,
    );
  }
}

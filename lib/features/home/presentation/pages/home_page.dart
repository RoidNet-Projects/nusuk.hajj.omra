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
          // Global Background Pattern
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),

          Positioned.fill(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // 1. Ads Block (Slider & Native Ad grouped inside a static parallax container)
                SliverToBoxAdapter(
                  child: AnimatedBuilder(
                    animation: _scrollController,
                    builder: (context, child) {
                      double offset = 0.0;
                      if (_scrollController.hasClients) {
                        offset = _scrollController.offset.clamp(0.0, double.infinity);
                      }
                      return Transform.translate(
                        offset: Offset(0, offset),
                        child: child,
                      );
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
                  ),
                ),

                // 2. Main Content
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
}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/utils/rating_utils.dart';
import '../providers/slider_provider.dart';
import '../../domain/content_model.dart';
import '../../data/mock_content.dart';
import '../widgets/currency_exchange_block.dart';
import '../widgets/live_broadcast_block.dart';
import '../../../../core/widgets/ads_widgets.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
    final PageController _pageController = PageController(initialPage: 10000);
    final ScrollController _scrollController = ScrollController();

    Timer? _sliderTimer;
    bool _sliderInitialized = false;

    @override
    void initState() {
      super.initState();
      _scrollController.addListener(_scrollListener);
      _startSliderTimer();
      _checkAndRequestReview();
    }

    void _scrollListener() {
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


    void _startSliderTimer() {
      _sliderTimer?.cancel();
      _sliderTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (_pageController.hasClients && _pageController.page != null) {
          final sliderAsync = ref.read(sliderProvider);
          sliderAsync.whenData((items) {
            if (items.length <= 1) return;
            
            // Move "Left to Right" in RTL by decrementing index
            _pageController.animateToPage(
              _pageController.page!.round() - 1,
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeInOut,
            );
          });
        }
      });
    }

    @override
    void dispose() {
      _scrollController.removeListener(_scrollListener);
      _sliderTimer?.cancel();
      _scrollController.dispose();
      _pageController.dispose();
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
                // 1. Ads Block (Slider)
                sliderAsync.when(
                  data: (items) => items.isEmpty
                      ? const SliverToBoxAdapter(child: SizedBox.shrink())
                      : SliverToBoxAdapter(
                          child: Padding(
                            padding: const EdgeInsets.fromLTRB(16, 10, 16, 10),
                            child: SizedBox(
                              height: 140,
                              child: Container(
                                decoration: BoxDecoration(
                                  borderRadius: BorderRadius.circular(20),
                                  boxShadow: [
                                    BoxShadow(
                                      color: Colors.black.withValues(alpha: 0.1),
                                      blurRadius: 10,
                                      offset: const Offset(0, 4),
                                    ),
                                  ],
                                ),
                                clipBehavior: Clip.antiAlias,
                                child: _buildSlider(),
                              ),
                            ),
                          ),
                        ),
                  loading: () => const SliverToBoxAdapter(child: SizedBox.shrink()),
                  error: (e, s) => const SliverToBoxAdapter(child: SizedBox.shrink()),
                ),

                // 2. Native Ad (Main)
                const SliverToBoxAdapter(
                  child: NativeAdBlock(),
                ),

              // 3. Main Content
              SliverToBoxAdapter(
                child: Container(
                  width: double.infinity,
                  decoration: const BoxDecoration(
                    color: AppColors.background,
                    borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildCategoriesGrid(),
                      const SizedBox(height: 16),
                      _buildTasbihBanner(),
                      const SizedBox(height: 16),
                      const LiveBroadcastBlock(),
                      const SizedBox(height: 16),
                      _buildQuickServices(),
                      const SizedBox(height: 16),
                      const CurrencyExchangeBlock(),
                      const SizedBox(height: 40),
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

  Widget _buildSimpleAppBar() {
    return SliverAppBar(
      floating: true,
      pinned: true,
      elevation: 0,
      backgroundColor: Colors.white,
      foregroundColor: AppColors.primary,
      title: const Text(AppConfig.appNameAr),
      centerTitle: true,
    );
  }

  Widget _buildCategoriesGrid() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('التصنيفات الرئيسية', style: AppTypography.h2),
          const SizedBox(height: 16),
          GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: 2,
              crossAxisSpacing: 12,
              mainAxisSpacing: 12,
              childAspectRatio: 1.2,
            ),
            itemCount: mockCategories.length,
            itemBuilder: (context, index) {
              final cat = mockCategories[index];
              return _buildCategoryCard(cat);
            },
          ),
        ],
      ),
    );
  }

  Widget _buildSlider() {
    final sliderAsync = ref.watch(sliderProvider);

    return sliderAsync.when(
      data: (items) {
        if (items.isEmpty) return const SizedBox.shrink();
        
        return Stack(
          alignment: Alignment.bottomCenter,
          children: [
            PageView.builder(
              controller: _pageController,
              onPageChanged: (index) {
                // Index changed
              },
              itemBuilder: (context, index) {
                // Initialize to start at index 0 of the items
                if (!_sliderInitialized) {
                  _sliderInitialized = true;
                  final startPage = 10000 - (10000 % items.length);
                  WidgetsBinding.instance.addPostFrameCallback((_) {
                    _pageController.jumpToPage(startPage);
                  });
                }

                final item = items[index % items.length];
                return GestureDetector(
                  onTap: () => _handleSliderTap(item),
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl,
                    fit: BoxFit.cover,
                    httpHeaders: const {
                      'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
                    },
                    placeholder: (context, url) => Container(
                      color: Colors.grey[200],
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) => Image.asset(AppAssets.hero, fit: BoxFit.cover),
                  ),
                );
              },
            ),
            IgnorePointer(
              child: Positioned.fill(
                child: Container(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topCenter,
                      end: Alignment.bottomCenter,
                      colors: [
                        Colors.black.withValues(alpha: 0.1),
                        Colors.transparent,
                        Colors.black.withValues(alpha: 0.3),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (err, stack) => Image.asset(AppAssets.hero, fit: BoxFit.cover),
    );
  }

  void _handleSliderTap(SliderItem item) async {
    if (item.linkType == 'external') {
      final uri = Uri.parse(item.link);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    } else if (item.linkType == 'internal') {
      if (item.link.isNotEmpty) {
        context.push(item.link);
      }
    }
  }


  Widget _buildCategoryCard(Category category) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () {
          if (category.subCategories.length == 1) {
            context.push(AppRoutes.articlesList, extra: category.subCategories.first);
          } else {
            context.push(AppRoutes.subCategories, extra: category);
          }
        },
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Image.asset(category.icon, height: 50),
            const SizedBox(height: 8),
            Text(category.title, style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.bold)),
          ],
        ),
      ),
    ).animate().scale(delay: 50.ms, duration: 300.ms);
  }

  Widget _buildTasbihBanner() {
    return Container(
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.greenGradient,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => context.push(AppRoutes.tasbih),
          borderRadius: BorderRadius.circular(24),
          child: Padding(
            padding: const EdgeInsets.all(20),
            child: Row(
              children: [
                Expanded(
                  flex: 3,
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'المسبحة الإلكترونية', 
                        style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)
                      ),
                      const SizedBox(height: 4),
                      const Text(
                        'سبح في أي وقت وفي أي مكان', 
                        style: TextStyle(color: Colors.white70, fontSize: 11)
                      ),
                      const SizedBox(height: 12),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: const Text(
                          'ابدأ التسبيح الآن',
                          style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(
                  flex: 2,
                  child: Transform.scale(
                    scale: 1.5,
                    child: Image.asset(AppAssets.sabah, height: 90),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildQuickServices() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text('خدمات سريعة', style: AppTypography.h2),
          const SizedBox(height: 16),
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceEvenly,
            children: [
              _buildServiceItem('النجدة (SOS)', Icons.emergency, () => _showEmergencyBottomSheet(), color: AppColors.error),
              _buildServiceItem('المستكشف', Icons.map_outlined, () => context.push(AppRoutes.exploration)),
              _buildServiceItem('صرف العملات', Icons.currency_exchange, () => context.push(AppRoutes.currency)),
              _buildServiceItem('قطار الحرمين', Icons.train, () async {
                final uri = Uri.parse('https://sar.hhr.sa/ar/');
                if (await canLaunchUrl(uri)) {
                  await launchUrl(uri, mode: LaunchMode.externalApplication);
                }
              }),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem(String title, IconData icon, VoidCallback onTap, {Color? color}) {
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(50),
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.white,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 5,
                  offset: const Offset(0, 2),
                ),
              ],
            ),
            child: Icon(icon, color: color ?? AppColors.primary, size: 24),
          ),
          const SizedBox(height: 8),
          SizedBox(
            width: 70,
            child: Text(
              title,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 10, 
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _showEmergencyBottomSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return DraggableScrollableSheet(
          initialChildSize: 0.6,
          minChildSize: 0.4,
          maxChildSize: 0.9,
          builder: (_, scrollController) {
            return Container(
              decoration: const BoxDecoration(
                color: Colors.white,
                borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
              ),
              child: SafeArea(
                top: false,
                child: ListView(
                  controller: scrollController,
                  padding: EdgeInsets.zero,
                  children: [
                    const SizedBox(height: 12),
                    Center(
                      child: Container(
                        width: 40,
                        height: 4,
                        decoration: BoxDecoration(
                          color: Colors.grey[300],
                          borderRadius: BorderRadius.circular(2),
                        ),
                      ),
                    ),
                    const Padding(
                      padding: EdgeInsets.symmetric(vertical: 20),
                      child: Text(
                        'أرقام الطوارئ (بدون إنترنت)',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.error,
                        ),
                      ),
                    ),
                    const Divider(height: 1),
                    _buildEmergencyItem('رقم الطوارئ الموحد (مكة والمدينة)', '911', Icons.emergency_share),
                    _buildEmergencyItem('الإسعاف (الهلال الأحمر)', '997', Icons.medical_services),
                    _buildEmergencyItem('وزارة الحج (إرشاد المفقودين)', '1966', Icons.person_search),
                    _buildEmergencyItem('أمن الطرق', '996', Icons.local_police),
                    _buildEmergencyItem('الشرطة', '999', Icons.policy),
                    _buildEmergencyItem('الدفاع المدني (حريق وإنقاذ)', '998', Icons.fire_truck),
                    _buildEmergencyItem('استشارات صحية (وزارة الصحة)', '937', Icons.health_and_safety),
                    const SizedBox(height: 20),
                  ],
                ),
              ),
            );
          },
        );
      },
    );
  }

  Widget _buildEmergencyItem(String title, String number, IconData icon) {
    return ListTile(
      leading: Container(
        padding: const EdgeInsets.all(8),
        decoration: BoxDecoration(
          color: AppColors.error.withValues(alpha: 0.1),
          shape: BoxShape.circle,
        ),
        child: Icon(icon, color: AppColors.error, size: 24),
      ),
      title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
      subtitle: Text(number, style: const TextStyle(color: AppColors.error, fontWeight: FontWeight.bold)),
      trailing: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
        decoration: BoxDecoration(
          color: AppColors.error,
          borderRadius: BorderRadius.circular(20),
        ),
        child: const Text(
          'اتصال',
          style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 12),
        ),
      ),
      onTap: () async {
        final uri = Uri.parse('tel:$number');
        if (await canLaunchUrl(uri)) {
          await launchUrl(uri);
        }
      },
    );
  }

}

import 'package:flutter/material.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:url_launcher/url_launcher.dart';
import 'dart:async';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_routes.dart';
import '../providers/slider_provider.dart';
import '../../domain/content_model.dart';
import '../../data/mock_content.dart';
import '../widgets/currency_exchange_block.dart';
import '../widgets/live_broadcast_block.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
    final PageController _pageController = PageController();
    final ScrollController _scrollController = ScrollController();

    Timer? _sliderTimer;

    @override
    void initState() {
      super.initState();

      _startSliderTimer();
    }

    bool _isForward = true;

    void _startSliderTimer() {
      _sliderTimer?.cancel();
      _sliderTimer = Timer.periodic(const Duration(seconds: 5), (timer) {
        if (_pageController.hasClients) {
          final sliderAsync = ref.read(sliderProvider);
          sliderAsync.whenData((items) {
            if (items.length <= 1) return;
            
            int currentPage = _pageController.page!.round();
            int nextIndex;
            
            if (_isForward) {
              nextIndex = currentPage + 1;
              if (nextIndex >= items.length) {
                nextIndex = items.length - 2;
                _isForward = false;
              }
            } else {
              nextIndex = currentPage - 1;
              if (nextIndex < 0) {
                nextIndex = 1;
                _isForward = true;
              }
            }
            
            _pageController.animateToPage(
              nextIndex,
              duration: const Duration(milliseconds: 1000),
              curve: Curves.easeInOut,
            );
          });
        }
      });
    }

    @override
    void dispose() {
      _sliderTimer?.cancel();
      _scrollController.dispose();
      _pageController.dispose();
      super.dispose();
    }

  @override
  Widget build(BuildContext context) {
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

          // Top Ads Block (Fixed behind the content)
          Positioned(
            top: 10,
            left: 16,
            right: 16,
            child: Container(
              height: 130, // Matches Tasbih section height (20 padding + 90 image + 20 padding)
              decoration: BoxDecoration(
                borderRadius: BorderRadius.circular(25),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.1),
                    blurRadius: 15,
                    offset: const Offset(0, 5),
                  ),
                ],
              ),
              clipBehavior: Clip.antiAlias,
              child: _buildSlider(),
            ),
          ),

          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Transparent space for the ads at the top
              const SliverToBoxAdapter(
                child: SizedBox(height: 150), // 10 top + 130 height + 10 margin
              ),

              SliverToBoxAdapter(
                child: Container(
                  decoration: BoxDecoration(
                    color: AppColors.background,
                    image: DecorationImage(
                      image: AssetImage(AppAssets.islamicBg),
                      fit: BoxFit.cover,
                      opacity: 0.08,
                    ),
                  ),
                  child: Column(
                    children: [
                      _buildCategoriesGrid(),
                      _buildTasbihBanner(),
                      const LiveBroadcastBlock(),
                      _buildQuickServices(),
                      const CurrencyExchangeBlock(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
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
              itemCount: items.length,
              itemBuilder: (context, index) {
                final item = items[index];
                return GestureDetector(
                  onTap: () => _handleSliderTap(item),
                  child: CachedNetworkImage(
                    imageUrl: item.imageUrl,
                    fit: BoxFit.cover,
                    placeholder: (context, url) => Container(
                      color: Colors.grey[200],
                      child: const Center(child: CircularProgressIndicator()),
                    ),
                    errorWidget: (context, url, error) => Image.asset(AppAssets.hero, fit: BoxFit.cover),
                  ),
                );
              },
            ),
            Positioned.fill(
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
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: List.generate(
                  items.length,
                  (index) => Container(
                    width: 6,
                    height: 6,
                    margin: const EdgeInsets.symmetric(horizontal: 3),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: Colors.white.withValues(alpha: 0.8),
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
    }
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
      padding: const EdgeInsets.all(20),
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
      child: Row(
        children: [
          Expanded(
            flex: 3,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                const Text('المسبحة الإلكترونية', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 4),
                const Text('سبح في أي وقت وفي أي مكان', style: TextStyle(color: Colors.white70, fontSize: 11)),
                const SizedBox(height: 12),
                ElevatedButton(
                  onPressed: () => context.push(AppRoutes.tasbih),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.white,
                    foregroundColor: AppColors.primary,
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                  child: const Text('ابدأ التسبيح الآن'),
                ),
              ],
            ),
          ),
          Expanded(
            flex: 2,
            child: Transform.scale(
              scale: 1.5, // Scale up the image internally to remove apparent padding
              child: Image.asset(AppAssets.sabah, height: 90),
            ),
          ),
        ],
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
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                _buildServiceItem('النجدة (SOS)', Icons.emergency, () => _showEmergencyBottomSheet(), color: AppColors.error),
                const SizedBox(width: 20),
                _buildServiceItem('المستكشف', Icons.map_outlined, () => context.push(AppRoutes.exploration)),
                const SizedBox(width: 20),
                _buildServiceItem('صرف العملات', Icons.currency_exchange, () => context.push(AppRoutes.currency)),
                const SizedBox(width: 20),
                _buildServiceItem('تصاريح الحج', Icons.assignment_turned_in, () {}),
                const SizedBox(width: 20),
                _buildServiceItem('المواصلات', Icons.directions_bus, () {}),
                const SizedBox(width: 20),
                _buildServiceItem('السكن', Icons.hotel, () {}),
                const SizedBox(width: 20),
                _buildServiceItem('الدعم', Icons.headset_mic, () {}),
              ],
            ),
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

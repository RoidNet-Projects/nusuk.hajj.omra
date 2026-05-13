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

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
    int _currentIndex = 0;
    final PageController _pageController = PageController();
    final ScrollController _scrollController = ScrollController();
    double _scrollOffset = 0;
    Timer? _sliderTimer;

    @override
    void initState() {
      super.initState();
      _scrollController.addListener(() {
        setState(() {
          _scrollOffset = _scrollController.offset;
        });
      });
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

  void _onNavTap(int index) {
    setState(() => _currentIndex = index);
    if (index == 1) {
      context.push(AppRoutes.favorites);
    } else if (index == 2) {
      context.push(AppRoutes.tasbih);
    } else if (index == 3) {
      context.push(AppRoutes.quran);
    }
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
        // Standardized AppBar style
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

          CustomScrollView(
            controller: _scrollController,
            slivers: [
              // Standardized Ads Block
              SliverToBoxAdapter(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 24, 16, 8),
                  child: Container(
                    height: 200,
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
              ),

              SliverToBoxAdapter(
                child: Container(
                  decoration: const BoxDecoration(
                    color: Colors.transparent, // Removed rounding and solid background to show global pattern better
                  ),
                  child: Column(
                    children: [
                      const SizedBox(height: 10),
                      _buildCategoriesGrid(),
                      _buildTasbihBanner(),
                      _buildQuickServices(),
                      const SizedBox(height: 40),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
      bottomNavigationBar: _buildBottomNav(),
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
            child: Image.asset(AppAssets.sabah, height: 90),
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
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              _buildServiceItem('تصاريح الحج', Icons.assignment_turned_in),
              _buildServiceItem('المواصلات', Icons.directions_bus),
              _buildServiceItem('السكن', Icons.hotel),
              _buildServiceItem('الدعم', Icons.headset_mic),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildServiceItem(String title, IconData icon) {
    return Column(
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
          child: Icon(icon, color: AppColors.primary, size: 24),
        ),
        const SizedBox(height: 8),
        SizedBox(
          width: 70,
          child: Text(
            title,
            textAlign: TextAlign.center,
            style: const TextStyle(fontSize: 10, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }

  Widget _buildBottomNav() {
    return BottomNavigationBar(
      currentIndex: _currentIndex,
      onTap: _onNavTap,
      selectedItemColor: AppColors.primary,
      unselectedItemColor: Colors.grey,
      type: BottomNavigationBarType.fixed,
      items: const [
        BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
        BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'المفضلة'),
        BottomNavigationBarItem(icon: Icon(Icons.radio_button_checked), label: 'المسبحة'),
        BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'القرآن'),
      ],
    );
  }
}

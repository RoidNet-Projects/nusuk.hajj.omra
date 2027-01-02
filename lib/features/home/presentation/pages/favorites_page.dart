import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../providers/favorites_provider.dart';
import '../../domain/content_model.dart';
import '../../data/mock_content.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/ads_widgets.dart';

class FavoritesPage extends ConsumerWidget {
  const FavoritesPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final favoriteIds = ref.watch(favoritesProvider);
    
    // Flatten all articles from mock data to find the favorites
    final allArticles = mockCategories
        .expand((c) => c.subCategories)
        .expand((sc) => sc.articles)
        .toList();
    
    final favoriteArticles = allArticles.where((a) => favoriteIds.contains(a.id)).toList();

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('المفضلة'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),
          favoriteArticles.isEmpty
              ? _buildEmptyState()
              : ListView.separated(
                  padding: const EdgeInsets.all(16),
                  // One labelled native after every 5 favourites, only
                  // with at least 6 favourites, never at the end.
                  itemCount: favoriteArticles.length +
                      (favoriteArticles.length >= 6
                          ? (favoriteArticles.length - 1) ~/ 5
                          : 0),
                  separatorBuilder: (context, index) =>
                      const SizedBox(height: 12),
                  itemBuilder: (context, index) {
                    final showAds = favoriteArticles.length >= 6;
                    if (showAds && (index + 1) % 6 == 0) {
                      return const NativeAdBlock();
                    }
                    final articleIndex =
                        showAds ? index - (index ~/ 6) : index;
                    return _buildFavoriteCard(
                        context, ref, favoriteArticles[articleIndex],
                        articleIndex);
                  },
                ),
        ],
      ),
    );
  }

  Widget _buildEmptyState() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.favorite_border, size: 80, color: Colors.grey[300]),
          const SizedBox(height: 16),
          const Text(
            'لا توجد مقالات في المفضلة',
            style: TextStyle(fontSize: 18, color: Colors.grey, fontWeight: FontWeight.bold),
          ),
          const SizedBox(height: 8),
          const Text(
            'أضف المقالات التي تهمك للوصول إليها لاحقاً',
            style: TextStyle(fontSize: 14, color: Colors.grey),
          ),
        ],
      ),
    ).animate().fadeIn();
  }

  Widget _buildFavoriteCard(BuildContext context, WidgetRef ref, Article article, int index) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.04),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => context.push(AppRoutes.articleDetail, extra: article),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: Colors.red.withValues(alpha: 0.05),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(Icons.favorite, color: Colors.red, size: 24),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      article.title,
                      style: AppTypography.bodyLarge.copyWith(fontWeight: FontWeight.bold, color: AppColors.textPrimary),
                    ),
                  ],
                ),
              ),
              IconButton(
                icon: const Icon(Icons.delete_outline, color: Colors.grey),
                onPressed: () => ref.read(favoritesProvider.notifier).toggleFavorite(article.id),
              ),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 50).ms).slideY(begin: 0.1);
  }
}

import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../domain/content_model.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/widgets/ads_widgets.dart';

class SubCategoriesPage extends StatelessWidget {
  final Category category;

  const SubCategoriesPage({super.key, required this.category});

  @override
  Widget build(BuildContext context) {
    // Build a list of items: either a SubCategory or 'ad' marker
    final listItems = <dynamic>[];
    for (int i = 0; i < category.subCategories.length; i++) {
      listItems.add(category.subCategories[i]);
      // Insert an ad after every 3 subcategories
      if ((i + 1) % 3 == 0) {
        listItems.add('ad');
      }
    }
    // Always append an ad at the end if the list isn't empty and doesn't already end with an ad
    if (listItems.isNotEmpty && listItems.last != 'ad') {
      listItems.add('ad');
    }

    return Scaffold(
      backgroundColor: AppColors.background,
      body: Stack(
        children: [
          // Background Pattern
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),

          CustomScrollView(
            slivers: [
              SliverAppBar(
                expandedHeight: 180,
                pinned: true,
                backgroundColor: Colors.white,
                foregroundColor: AppColors.primary,
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    category.title, 
                    style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16),
                  ),
                  background: Stack(
                    fit: StackFit.expand,
                    children: [
                      Image.asset(AppAssets.hero, fit: BoxFit.cover),
                      Container(
                        decoration: BoxDecoration(
                          gradient: LinearGradient(
                            begin: Alignment.topCenter,
                            end: Alignment.bottomCenter,
                            colors: [
                              Colors.transparent,
                              Colors.black.withValues(alpha: 0.6),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              SliverPadding(
                padding: const EdgeInsets.all(16),
                sliver: SliverList(
                  delegate: SliverChildBuilderDelegate(
                    (context, index) {
                      final item = listItems[index];
                      if (item == 'ad') {
                        return const Padding(
                          padding: EdgeInsets.only(bottom: 12),
                          child: NativeAdBlock(),
                        );
                      }

                      final subCat = item as SubCategory;
                      return Padding(
                        padding: const EdgeInsets.only(bottom: 12),
                        child: _buildSubCategoryCard(context, subCat, index),
                      );
                    },
                    childCount: listItems.length,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSubCategoryCard(BuildContext context, SubCategory subCat, int index) {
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
        onTap: () => context.push(AppRoutes.articlesList, extra: subCat),
        borderRadius: BorderRadius.circular(20),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(10),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.05),
                  shape: BoxShape.circle,
                ),
                child: const Icon(Icons.folder_outlined, color: AppColors.primary),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(subCat.title, style: AppTypography.h3.copyWith(fontSize: 16)),
                    const SizedBox(height: 4),
                    Text(
                      '${subCat.articles.length} مواضيع',
                      style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
                    ),
                  ],
                ),
              ),
              const Icon(Icons.arrow_forward_ios, size: 14, color: AppColors.secondary),
            ],
          ),
        ),
      ),
    ).animate().fadeIn(delay: (index * 80).ms).slideX(begin: 0.1);
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../domain/content_model.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../providers/favorites_provider.dart';
import '../providers/font_size_provider.dart';

class ArticleDetailPage extends ConsumerWidget {
  final Article article;

  const ArticleDetailPage({super.key, required this.article});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isFav = ref.watch(favoritesProvider).contains(article.id);
    final fontSize = ref.watch(fontSizeProvider);

    // Split content into blocks using '---' as delimiter
    final blocks = article.content.split('---').where((s) => s.trim().isNotEmpty).toList();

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
                actions: [
                  IconButton(
                    icon: const Icon(Icons.text_increase, color: Colors.white),
                    onPressed: () => ref.read(fontSizeProvider.notifier).increase(),
                  ),
                  IconButton(
                    icon: const Icon(Icons.text_decrease, color: Colors.white),
                    onPressed: () => ref.read(fontSizeProvider.notifier).decrease(),
                  ),
                  IconButton(
                    icon: Icon(
                      isFav ? Icons.favorite : Icons.favorite_border,
                      color: isFav ? Colors.red : Colors.white,
                    ),
                    onPressed: () => ref.read(favoritesProvider.notifier).toggleFavorite(article.id),
                  ),
                ],
                flexibleSpace: FlexibleSpaceBar(
                  title: Text(
                    article.title, 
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
                              Colors.black.withValues(alpha: 0.7),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              
              // If only one block and no separator, show standard view
              // Otherwise show block view
              if (blocks.length <= 1 && !article.content.contains('---'))
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: _buildSingleBlock(article.content, fontSize),
                  ),
                )
              else
                SliverPadding(
                  padding: const EdgeInsets.all(16),
                  sliver: SliverList(
                    delegate: SliverChildBuilderDelegate(
                      (context, index) {
                        return Padding(
                          padding: const EdgeInsets.only(bottom: 20),
                          child: _buildContentBlock(context, blocks[index], fontSize, index),
                        );
                      },
                      childCount: blocks.length,
                    ),
                  ),
                ),
                
              const SliverToBoxAdapter(child: SizedBox(height: 40)),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildSingleBlock(String content, double fontSize) {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Text(
        content.trim(),
        style: AppTypography.bodyLarge.copyWith(
          height: 2.2,
          fontSize: fontSize,
          color: AppColors.textPrimary,
        ),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      ),
    );
  }

  Widget _buildContentBlock(BuildContext context, String blockContent, double fontSize, int index) {
    final lines = blockContent.trim().split('\n');
    String? title;
    String content = '';

    // Check if first line starts with # or ## as a title
    if (lines.isNotEmpty && (lines[0].startsWith('#') || lines[0].startsWith('##'))) {
      title = lines[0].replaceAll('#', '').trim();
      content = lines.sublist(1).join('\n').trim();
    } else {
      content = blockContent.trim();
    }

    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.05)),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (title != null)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.03),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.h3.copyWith(color: AppColors.secondary, fontSize: fontSize * 0.9),
              ),
            ),
          Padding(
            padding: const EdgeInsets.all(24),
            child: Text(
              content,
              style: AppTypography.bodyLarge.copyWith(
                height: 2.0,
                fontSize: fontSize,
                color: AppColors.textPrimary,
              ),
              textAlign: TextAlign.justify,
              textDirection: TextDirection.rtl,
            ),
          ),
          // Copy Button Bar
          Padding(
            padding: const EdgeInsets.only(bottom: 16, left: 16, right: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                TextButton.icon(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ النص', textAlign: TextAlign.center), duration: Duration(seconds: 1)),
                    );
                  },
                  icon: const Icon(Icons.copy, size: 18),
                  label: const Text('نسخ النص'),
                  style: TextButton.styleFrom(
                    foregroundColor: AppColors.secondary,
                    backgroundColor: AppColors.secondary.withValues(alpha: 0.08),
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 10),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(30)),
                  ),
                ),
                const SizedBox(width: 12),
                IconButton(
                  onPressed: () {
                    SharePlus.instance.share(ShareParams(text: content));
                  },
                  icon: const Icon(Icons.share, size: 20, color: AppColors.primary),
                  style: IconButton.styleFrom(
                    backgroundColor: AppColors.primary.withValues(alpha: 0.08),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(delay: (index * 100).ms).slideY(begin: 0.1);
  }
}

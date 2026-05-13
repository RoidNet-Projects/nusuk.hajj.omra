import 'package:flutter/material.dart';
import 'package:share_plus/share_plus.dart';
import '../../domain/content_model.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';

class ArticleDetailPage extends StatelessWidget {
  final Article article;

  const ArticleDetailPage({super.key, required this.article});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: Text(article.title, style: AppTypography.h2),
        centerTitle: true,
        actions: [
          IconButton(
            icon: const Icon(Icons.share_outlined),
            onPressed: () {
              Share.share('${article.title}\n\n${article.content}');
            },
          ),
          IconButton(
            icon: const Icon(Icons.favorite_border),
            onPressed: () {},
          ),
        ],
      ),
      body: Stack(
        children: [
          // Background Pattern
          Opacity(
            opacity: 0.1,
            child: Image.asset(
              AppAssets.pattern,
              width: double.infinity,
              height: double.infinity,
              fit: BoxFit.cover,
              repeat: ImageRepeat.repeat,
            ),
          ),
          SingleChildScrollView(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.white,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(color: AppColors.secondary.withValues(alpha: 0.3), width: 1),
                    boxShadow: [
                      BoxShadow(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        blurRadius: 20,
                        offset: const Offset(0, 10),
                      ),
                    ],
                  ),
                  child: Column(
                    children: [
                      // Ornament at the top
                      Icon(Icons.mosque_outlined, color: AppColors.secondary.withValues(alpha: 0.5), size: 40),
                      const SizedBox(height: 20),
                      Text(
                        article.content,
                        style: AppTypography.bodyLarge.copyWith(
                          height: 2.0,
                          fontSize: 18,
                          color: AppColors.textPrimary,
                        ),
                        textAlign: TextAlign.justify,
                        textDirection: TextDirection.rtl,
                      ),
                      const SizedBox(height: 20),
                      // Ornament at the bottom
                      Transform.rotate(
                        angle: 3.14159,
                        child: Icon(Icons.mosque_outlined, color: AppColors.secondary.withValues(alpha: 0.5), size: 40),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 30),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

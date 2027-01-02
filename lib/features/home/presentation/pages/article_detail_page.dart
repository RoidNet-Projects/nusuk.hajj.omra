import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_animate/flutter_animate.dart';
import 'package:flutter_markdown/flutter_markdown.dart';
import '../../domain/content_model.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../providers/favorites_provider.dart';
import '../providers/font_size_provider.dart';

import '../../../../core/widgets/ads_widgets.dart';
import '../../../../core/services/ad_service.dart';

class ArticleDetailPage extends ConsumerStatefulWidget {
  final Article article;

  const ArticleDetailPage({super.key, required this.article});

  @override
  ConsumerState<ArticleDetailPage> createState() => _ArticleDetailPageState();
}

class _ArticleDetailPageState extends ConsumerState<ArticleDetailPage> {
  final DateTime _openedAt = DateTime.now();
  bool _exitAdRequested = false;

  // Natural break only: after actually reading, when leaving the article.
  // Never on open, never on section/tab switch.
  void _maybeShowExitInterstitial() {
    if (_exitAdRequested) return;
    if (DateTime.now().difference(_openedAt) < const Duration(seconds: 15)) {
      return;
    }
    _exitAdRequested = true;
    AdService.showInterstitial(
      contentLength: widget.article.content.length,
      reason: 'article_read_complete',
    );
  }
  @override
  Widget build(BuildContext context) {
    final isFav = ref.watch(favoritesProvider).contains(widget.article.id);
    final fontSize = ref.watch(fontSizeProvider);

    // Split content into blocks using '---' as delimiter
    final blocks = widget.article.content.split('---').where((s) => s.trim().isNotEmpty).toList();

    // Build the list of widgets to display (Header + Content + Ads)
    final List<Widget> listItems = [];
    
    // 1. Add Title Header
    listItems.add(
      Padding(
        padding: const EdgeInsets.only(bottom: 20),
        child: Container(
          width: double.infinity,
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.05),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: Text(
            widget.article.title,
            textAlign: TextAlign.center,
            style: AppTypography.h2.copyWith(
              color: AppColors.primary,
              fontWeight: FontWeight.bold,
            ),
          ),
        ),
      ),
    );

    // 2. Content blocks; a native only after at least 1000 characters of
    // publisher content since the previous ad, at most 3 per article,
    // never after the last block (ads must not outweigh the content).
    var charsSinceAd = 0;
    var adsInserted = 0;
    for (int i = 0; i < blocks.length; i++) {
      charsSinceAd += blocks[i].length;
      listItems.add(
        Padding(
          padding: const EdgeInsets.only(bottom: 24),
          child: _buildContentPage(context, blocks[i], fontSize, i, blocks.length),
        ),
      );

      if (charsSinceAd >= 1000 &&
          adsInserted < 3 &&
          i != blocks.length - 1) {
        charsSinceAd = 0;
        adsInserted++;
        listItems.add(
          const Padding(
            padding: EdgeInsets.only(bottom: 24),
            child: NativeAdBlock(),
          ),
        );
      }
    }

    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) _maybeShowExitInterstitial();
      },
      child: Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(
            icon: const Icon(Icons.text_increase, color: AppColors.primary),
            onPressed: () => ref.read(fontSizeProvider.notifier).increase(),
          ),
          IconButton(
            icon: const Icon(Icons.text_decrease, color: AppColors.primary),
            onPressed: () => ref.read(fontSizeProvider.notifier).decrease(),
          ),
          IconButton(
            icon: Icon(
              isFav ? Icons.favorite : Icons.favorite_border,
              color: isFav ? Colors.red : AppColors.primary,
            ),
            onPressed: () => ref.read(favoritesProvider.notifier).toggleFavorite(widget.article.id),
          ),
        ],
      ),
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

          // Render the pre-built list of widgets. Reaching the end of
          // the article/dua after really reading it is a completion
          // break (once per article; the return-home path shares the
          // same once-flag, so the two can never double-show).
          NotificationListener<ScrollEndNotification>(
            onNotification: (n) {
              if (n.metrics.extentAfter < 200) {
                _maybeShowExitInterstitial();
              }
              return false;
            },
            child: ListView(
              padding:
                  const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
              children: listItems,
            ),
          ),
        ],
      ),
      ),
    );
  }

  Widget _buildContentPage(BuildContext context, String blockContent, double fontSize, int index, int total) {
    final lines = blockContent.trim().split('\n');
    String? title;
    String content = '';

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
        children: [
          if (title != null)
            Container(
              width: double.infinity,
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 15),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.03),
                borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
              ),
              child: Text(
                title,
                textAlign: TextAlign.center,
                style: AppTypography.h3.copyWith(
                  color: AppColors.secondary, 
                  fontSize: fontSize * 1.1,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
          
          Padding(
            padding: const EdgeInsets.all(24),
            child: MarkdownBody(
              data: content,
              selectable: true,
              softLineBreak: true,
              styleSheet: _getMarkdownStyle(fontSize),
            ),
          ),

          // Bottom Bar Actions
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              border: Border(top: BorderSide(color: Colors.grey.shade100)),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                IconButton(
                  onPressed: () {
                    Clipboard.setData(ClipboardData(text: content));
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('تم نسخ النص', textAlign: TextAlign.center)),
                    );
                  },
                  icon: const Icon(Icons.copy, color: AppColors.secondary),
                  tooltip: 'نسخ',
                ),
                Builder(
                  builder: (context) => IconButton(
                    onPressed: () {
                      final box = context.findRenderObject() as RenderBox?;
                      final sharePositionOrigin = box != null
                          ? box.localToGlobal(Offset.zero) & box.size
                          : null;
                      SharePlus.instance.share(
                        ShareParams(
                          text: content,
                          sharePositionOrigin: sharePositionOrigin,
                        ),
                      );
                    },
                    icon: const Icon(Icons.share, color: AppColors.primary),
                    tooltip: 'مشاركة',
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms).scale(begin: const Offset(0.95, 0.95));
  }

  MarkdownStyleSheet _getMarkdownStyle(double fontSize) {
    return MarkdownStyleSheet(
      p: AppTypography.bodyLarge.copyWith(
        height: 2.0,
        fontSize: fontSize,
        color: AppColors.textPrimary,
      ),
      h1: AppTypography.h1.copyWith(fontSize: fontSize * 1.4, color: AppColors.primary),
      h2: AppTypography.h2.copyWith(fontSize: fontSize * 1.2, color: AppColors.primary),
      h3: AppTypography.h3.copyWith(fontSize: fontSize * 1.1, color: AppColors.secondary),
      listBullet: AppTypography.bodyLarge.copyWith(fontSize: fontSize, color: AppColors.primary),
      textAlign: WrapAlignment.center, // Center align for better "Quran-like" look
      pPadding: const EdgeInsets.only(bottom: 8),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../providers/quran_provider.dart';
import '../../domain/models/quran_page.dart';

class MushafPageView extends ConsumerStatefulWidget {
  final int initialPage;

  const MushafPageView({super.key, required this.initialPage});

  @override
  ConsumerState<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends ConsumerState<MushafPageView> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    // Quran pages are 1-604, PageView index is 0-603
    _pageController = PageController(initialPage: widget.initialPage - 1);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFFFDF7E9),
      appBar: AppBar(
        title: const Text('المصحف الشريف', style: TextStyle(fontFamily: 'Almarai', fontWeight: FontWeight.bold)),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: 604,
        reverse: false, // In RTL (Arabic) mode, false means swiping to the right to go to the next page
        itemBuilder: (context, index) {
          final pageNumber = index + 1;
          return MushafPage(pageNumber: pageNumber);
        },
      ),
    );
  }
}

class MushafPage extends ConsumerWidget {
  final int pageNumber;

  const MushafPage({super.key, required this.pageNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageAsync = ref.watch(quranPageProvider(pageNumber));

    return pageAsync.when(
      data: (page) => _buildPageDecorated(context, page),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('خطأ: $e')),
    );
  }

  Widget _buildPageDecorated(BuildContext context, QuranPage page) {
    return Container(
      color: const Color(0xFFFDF7E9),
      child: Stack(
        children: [
          // Background subtle pattern
          Positioned.fill(
            child: Opacity(
              opacity: 0.04,
              child: Image.asset(AppAssets.islamicBg, fit: BoxFit.cover),
            ),
          ),

          // The Advanced Islamic Frame
          Positioned.fill(
            child: CustomPaint(
              painter: QuranFramePainter(color: AppColors.primary),
            ),
          ),

          // Content Area - Optimized Padding
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 15, vertical: 25),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      alignment: Alignment.center,
                      child: Container(
                        width: MediaQuery.of(context).size.width - 30, // Utilize max possible width inside frame
                        padding: const EdgeInsets.symmetric(horizontal: 10),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: _buildPageContent(page),
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Page Number within the notch
                const SizedBox(height: 10),
                Text(
                  '$pageNumber',
                  style: const TextStyle(
                    fontFamily: 'Almarai',
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 400.ms);
  }

  List<Widget> _buildPageContent(QuranPage page) {
    List<Widget> content = [];
    
    // Group verses by Surah
    Map<int, List<QuranVerse>> surahGroups = {};
    List<int> surahOrder = [];
    
    for (var verse in page.verses) {
      if (!surahGroups.containsKey(verse.surah)) {
        surahGroups[verse.surah] = [];
        surahOrder.add(verse.surah);
      }
      surahGroups[verse.surah]!.add(verse);
    }

    for (var surahId in surahOrder) {
      final verses = surahGroups[surahId]!;
      final firstVerse = verses.first;
      
      // Surah Header
      content.add(_buildSurahHeader(firstVerse.surahName, firstVerse.totalVerses));
      
      // Bismillah
      if (surahId != 1 && surahId != 9 && firstVerse.isFirstAyah) {
        content.add(const Padding(
          padding: EdgeInsets.symmetric(vertical: 8),
          child: Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Uthmani', fontSize: 28, color: Color(0xFF2D2D2D)),
          ),
        ));
      }

      // Combine all verses of this surah on this page into ONE text block
      final combinedText = verses.map((v) => v.text).join(' ');
      
      content.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          combinedText,
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Uthmani',
            fontSize: 45, // Massive base font to let FittedBox scale it to max possible
            height: 1.6,
            color: Color(0xFF2D2D2D),
            letterSpacing: 0,
            wordSpacing: 1,
          ),
        ),
      ));
    }
    return content;
  }

  Widget _buildSurahHeader(String name, int? verseCount) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 15),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Divider(color: AppColors.primary.withValues(alpha: 0.2), thickness: 1.5),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 8),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF7E9),
              borderRadius: BorderRadius.circular(25),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 1.2),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.04),
                  blurRadius: 6,
                  offset: const Offset(0, 3),
                ),
              ],
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'سورة $name',
                  style: const TextStyle(
                    fontFamily: 'Almarai',
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                    color: Color(0xFF1B5E20),
                  ),
                ),
                if (verseCount != null) ...[
                  const SizedBox(width: 10),
                  Container(width: 1.5, height: 16, color: AppColors.primary.withValues(alpha: 0.3)),
                  const SizedBox(width: 10),
                  Text(
                    '$verseCount آية',
                    style: TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 12,
                      color: AppColors.primary.withValues(alpha: 0.8),
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class QuranFramePainter extends CustomPainter {
  final Color color;

  QuranFramePainter({required this.color});

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = color.withValues(alpha: 0.6)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3;

    final innerPaint = Paint()
      ..color = color.withValues(alpha: 0.2)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 1;

    final rect = Rect.fromLTWH(15, 15, size.width - 30, size.height - 30);
    final innerRect = Rect.fromLTWH(22, 22, size.width - 44, size.height - 44);

    // Draw main borders
    canvas.drawRRect(RRect.fromRectAndRadius(rect, const Radius.circular(10)), paint);
    canvas.drawRRect(RRect.fromRectAndRadius(innerRect, const Radius.circular(8)), innerPaint);

    // Draw Corner Ornaments
    _drawCorner(canvas, Offset(15, 15), 0);
    _drawCorner(canvas, Offset(size.width - 15, 15), 1.57);
    _drawCorner(canvas, Offset(size.width - 15, size.height - 15), 3.14);
    _drawCorner(canvas, Offset(15, size.height - 15), 4.71);

    // Draw Bottom Notch for page number
    final notchPath = Path()
      ..moveTo(size.width / 2 - 30, size.height - 15)
      ..quadraticBezierTo(size.width / 2 - 25, size.height - 5, size.width / 2, size.height - 5)
      ..quadraticBezierTo(size.width / 2 + 25, size.height - 5, size.width / 2 + 30, size.height - 15)
      ..close();
    
    canvas.drawPath(notchPath, Paint()..color = const Color(0xFFFDF7E9)); // Background color to clear the notch
    canvas.drawPath(notchPath, paint);
  }

  void _drawCorner(Canvas canvas, Offset offset, double rotation) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.rotate(rotation);
    
    final p = Paint()
      ..color = color
      ..style = PaintingStyle.fill;

    // Small decorative diamond/square at corner
    canvas.drawRect(const Rect.fromLTWH(-5, -5, 10, 10), p);
    canvas.drawCircle(Offset.zero, 8, Paint()..color = color.withValues(alpha: 0.2));
    
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

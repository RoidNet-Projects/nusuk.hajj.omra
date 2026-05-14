import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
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
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios),
          onPressed: () => Navigator.of(context).pop(),
        ),
      ),
      body: Directionality(
        textDirection: TextDirection.rtl,
        child: PageView.builder(
          controller: _pageController,
          itemCount: 604,
          reverse: false, // In RTL mode, this enables swiping to the right for next page
          itemBuilder: (context, index) {
            final pageNumber = index + 1;
            return MushafPage(pageNumber: pageNumber);
          },
        ),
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
      data: (page) => _buildMushafLayout(context, page),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('خطأ: $e')),
    );
  }

  Widget _buildMushafLayout(BuildContext context, QuranPage page) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xFFFDF7E9),
        image: DecorationImage(
          image: AssetImage(AppAssets.islamicBg),
          opacity: 0.03,
          fit: BoxFit.cover,
        ),
      ),
      child: Stack(
        children: [
          // Islamic Frame
          Positioned.fill(
            child: CustomPaint(
              painter: QuranFramePainter(color: AppColors.primary),
            ),
          ),

          // Actual Content
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
            child: Column(
              children: [
                Expanded(
                  child: Center(
                    child: FittedBox(
                      fit: BoxFit.contain, // MUST fit without scroll
                      alignment: Alignment.center,
                      child: Container(
                        width: MediaQuery.of(context).size.width - 40,
                        padding: const EdgeInsets.symmetric(horizontal: 5),
                        child: Column(
                          mainAxisSize: MainAxisSize.min,
                          children: _buildPageContent(page),
                        ),
                      ),
                    ),
                  ),
                ),
                
                // Page Number
                const SizedBox(height: 5),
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
    );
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
          padding: EdgeInsets.symmetric(vertical: 10),
          child: Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            textAlign: TextAlign.center,
            style: TextStyle(fontFamily: 'Uthmani', fontSize: 35, color: Color(0xFF2D2D2D)),
          ),
        ));
      }

      // COMBINE ALL VERSES INTO ONE BLOCK
      final String fullText = verses.map((v) => v.text).join(' ');
      
      content.add(Text(
        fullText,
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: const TextStyle(
          fontFamily: 'Uthmani',
          fontSize: 40, // Base font size, will be scaled by FittedBox
          height: 1.8,
          color: Color(0xFF2D2D2D),
        ),
      ));
    }
    return content;
  }

  Widget _buildSurahHeader(String name, int? verseCount) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 15),
      padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 15),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.05),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'سورة $name',
            style: const TextStyle(fontFamily: 'Almarai', fontSize: 18, fontWeight: FontWeight.bold, color: Color(0xFF1B5E20)),
          ),
          if (verseCount != null)
            Text(
              '$verseCount آية',
              style: const TextStyle(fontFamily: 'Almarai', fontSize: 14, color: AppColors.primary),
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
      ..color = color.withValues(alpha: 0.4)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2;

    // Outer Border
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(10, 10, size.width - 20, size.height - 20),
        const Radius.circular(15),
      ),
      paint,
    );

    // Corner Ornaments
    _drawCorner(canvas, Offset(10, 10), 0);
    _drawCorner(canvas, Offset(size.width - 10, 10), 1.57);
    _drawCorner(canvas, Offset(size.width - 10, size.height - 10), 3.14);
    _drawCorner(canvas, Offset(10, size.height - 10), 4.71);
  }

  void _drawCorner(Canvas canvas, Offset offset, double rotation) {
    canvas.save();
    canvas.translate(offset.dx, offset.dy);
    canvas.rotate(rotation);
    canvas.drawRect(const Rect.fromLTWH(-4, -4, 8, 8), Paint()..color = color);
    canvas.restore();
  }

  @override
  bool shouldRepaint(CustomPainter oldDelegate) => false;
}

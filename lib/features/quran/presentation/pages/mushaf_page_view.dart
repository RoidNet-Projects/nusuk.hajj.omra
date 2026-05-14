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

          // Actual Content — use LayoutBuilder to get exact available space
          Padding(
            padding: const EdgeInsets.only(left: 14, right: 14, top: 14, bottom: 6),
            child: Column(
              children: [
                // Main content area fills all available space
                Expanded(
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      return _AdaptiveQuranContent(
                        page: page,
                        pageNumber: pageNumber,
                        maxWidth: constraints.maxWidth,
                        maxHeight: constraints.maxHeight,
                      );
                    },
                  ),
                ),

                // Page Number — minimal space
                Padding(
                  padding: const EdgeInsets.only(top: 2),
                  child: Text(
                    '$pageNumber',
                    style: const TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary,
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
}

/// Dynamically scales the Quran text to fill the available space
/// without any scrolling, using binary search to find the optimal font size.
class _AdaptiveQuranContent extends StatelessWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;

  const _AdaptiveQuranContent({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
  });

  @override
  Widget build(BuildContext context) {
    // Find the optimal font size via binary search
    final optimalFontSize = _findOptimalFontSize();

    return SizedBox(
      width: maxWidth,
      height: maxHeight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.center,
        children: _buildPageContent(optimalFontSize),
      ),
    );
  }

  /// Binary search for the largest font size that fits within maxHeight
  double _findOptimalFontSize() {
    double low = 10.0;
    double high = 60.0;
    double best = low;

    // Calculate the fixed overhead (surah headers, bismillah, spacings)
    // to leave the rest for the verse text
    for (int i = 0; i < 20; i++) {
      final mid = (low + high) / 2;
      final totalHeight = _estimateTotalHeight(mid);

      if (totalHeight <= maxHeight) {
        best = mid;
        low = mid + 0.5;
      } else {
        high = mid - 0.5;
      }
    }

    return best;
  }

  /// Estimate the total rendered height for a given verse font size
  double _estimateTotalHeight(double fontSize) {
    double total = 0;

    // Group verses by Surah
    final Map<int, List<QuranVerse>> surahGroups = {};
    final List<int> surahOrder = [];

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

      // Surah Header height: compact header
      // fontSize for header = fontSize * 0.45 capped
      final headerFontSize = (fontSize * 0.45).clamp(11.0, 16.0);
      total += headerFontSize * 2.2 + 10; // header text + padding + margin

      // Bismillah
      if (surahId != 1 && surahId != 9 && firstVerse.isFirstAyah) {
        final bismillahSize = (fontSize * 0.7).clamp(14.0, 26.0);
        total += bismillahSize * 1.6 + 6; // bismillah text + vertical padding
      }

      // Verse text — calculate wrapped text height
      final String fullText = verses.map((v) => v.text).join(' ');

      // Estimate how many lines the text will wrap to
      final textPainter = TextPainter(
        text: TextSpan(
          text: fullText,
          style: TextStyle(
            fontFamily: 'Uthmani',
            fontSize: fontSize,
            height: 1.75,
          ),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
        maxLines: 1000,
      );
      textPainter.layout(maxWidth: maxWidth);
      total += textPainter.height;
    }

    return total;
  }

  List<Widget> _buildPageContent(double fontSize) {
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

      // Compact Surah Header
      content.add(_buildSurahHeader(
        firstVerse.surahName,
        firstVerse.totalVerses,
        fontSize,
      ));

      // Bismillah — compact
      if (surahId != 1 && surahId != 9 && firstVerse.isFirstAyah) {
        final bismillahSize = (fontSize * 0.7).clamp(14.0, 26.0);
        content.add(Padding(
          padding: const EdgeInsets.symmetric(vertical: 2),
          child: Text(
            'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Uthmani',
              fontSize: bismillahSize,
              color: const Color(0xFF2D2D2D),
            ),
          ),
        ));
      }

      // ALL VERSES combined into one justified block — fills full width
      final String fullText = verses.map((v) => v.text).join(' ');

      content.add(Text(
        fullText,
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'Uthmani',
          fontSize: fontSize,
          height: 1.75,
          color: const Color(0xFF2D2D2D),
        ),
      ));
    }
    return content;
  }

  Widget _buildSurahHeader(String name, int? verseCount, double fontSize) {
    final headerFontSize = (fontSize * 0.45).clamp(11.0, 16.0);
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 4),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.06),
        borderRadius: BorderRadius.circular(8),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.25)),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(
            'سورة $name',
            style: TextStyle(
              fontFamily: 'Almarai',
              fontSize: headerFontSize,
              fontWeight: FontWeight.bold,
              color: const Color(0xFF1B5E20),
            ),
          ),
          if (verseCount != null)
            Text(
              '$verseCount آية',
              style: TextStyle(
                fontFamily: 'Almarai',
                fontSize: headerFontSize - 2,
                color: AppColors.primary,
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

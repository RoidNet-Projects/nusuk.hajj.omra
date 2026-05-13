import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/constants/app_assets.dart';
import '../providers/quran_provider.dart';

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
      backgroundColor: const Color(0xFFFDF7E9), // Mushaf paper color
      appBar: AppBar(
        title: const Text('المصحف الشريف'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: PageView.builder(
        controller: _pageController,
        itemCount: 604,
        reverse: true, // Mushaf is read from right to left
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
      data: (page) => Container(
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
            // Decorative Islamic Frame
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.3),
                    width: 2,
                  ),
                  borderRadius: BorderRadius.circular(15),
                ),
              ),
            ),
            Positioned.fill(
              child: Container(
                margin: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  border: Border.all(
                    color: AppColors.primary.withValues(alpha: 0.1),
                    width: 1,
                  ),
                  borderRadius: BorderRadius.circular(10),
                ),
              ),
            ),

            // Content
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 25),
              child: Column(
                children: [
                  Expanded(
                    child: Center(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        child: SizedBox(
                          width: MediaQuery.of(context).size.width - 40,
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: _buildPageContent(page),
                          ),
                        ),
                      ),
                    ),
                  ),
                  
                  // Stylized Page Number
                  const SizedBox(height: 5),
                  Stack(
                    alignment: Alignment.center,
                    children: [
                      Icon(Icons.brightness_low, color: AppColors.primary.withValues(alpha: 0.2), size: 50),
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(color: AppColors.primary.withValues(alpha: 0.4), width: 1.5),
                        ),
                        child: Text(
                          '$pageNumber',
                          style: const TextStyle(
                            fontFamily: 'Almarai',
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      loading: () => const Center(child: CircularProgressIndicator()),
      error: (e, s) => Center(child: Text('خطأ: $e')),
    );
  }

  List<Widget> _buildPageContent(dynamic page) {
    List<Widget> content = [];
    int? currentSurah;

    for (var verse in page.verses) {
      if (currentSurah != verse.surah) {
        currentSurah = verse.surah;
        content.add(_buildSurahHeader(verse.surahName, verse.totalVerses));
        if (verse.surah != 1 && verse.surah != 9 && verse.isFirstAyah) {
          content.add(const Padding(
            padding: EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Uthmani',
                fontSize: 28,
                color: Color(0xFF2D2D2D),
              ),
            ),
          ));
        }
      }
      
      content.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 2),
        child: Text(
          verse.text,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Uthmani',
            fontSize: 26,
            height: 1.6,
            color: Color(0xFF2D2D2D),
          ),
        ),
      ));
    }
    return content;
  }

  Widget _buildSurahHeader(String name, int? verseCount) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.symmetric(vertical: 12),
      child: Stack(
        alignment: Alignment.center,
        children: [
          Divider(color: AppColors.primary.withValues(alpha: 0.2), thickness: 1),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 6),
            decoration: BoxDecoration(
              color: const Color(0xFFFDF7E9),
              borderRadius: BorderRadius.circular(20),
              border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.05),
                  blurRadius: 4,
                  offset: const Offset(0, 2),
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
                    color: Color(0xFF1B5E20), // Dark green
                  ),
                ),
                if (verseCount != null) ...[
                  const SizedBox(width: 8),
                  Container(
                    width: 1,
                    height: 15,
                    color: AppColors.primary.withValues(alpha: 0.3),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$verseCount آية',
                    style: TextStyle(
                      fontFamily: 'Almarai',
                      fontSize: 12,
                      color: AppColors.primary.withValues(alpha: 0.8),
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

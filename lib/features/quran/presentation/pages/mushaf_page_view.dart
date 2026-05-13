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
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 20),
        decoration: BoxDecoration(
          image: DecorationImage(
            image: AssetImage(AppAssets.islamicBg),
            opacity: 0.05,
            fit: BoxFit.cover,
          ),
        ),
        child: Column(
          children: [
            Expanded(
              child: Center(
                child: FittedBox(
                  fit: BoxFit.scaleDown, // Scale down content if it exceeds screen height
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
            const SizedBox(height: 10),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(15),
              ),
              child: Text(
                '$pageNumber',
                style: const TextStyle(
                  fontFamily: 'Almarai',
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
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
        content.add(_buildSurahHeader(verse.surahName));
        if (verse.surah != 1 && verse.surah != 9 && verse.isFirstAyah) {
          content.add(const Padding(
            padding: EdgeInsets.symmetric(vertical: 10),
            child: Text(
              'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Uthmani',
                fontSize: 26,
                color: AppColors.textPrimary,
              ),
            ),
          ));
        }
      }
      
      content.add(Padding(
        padding: const EdgeInsets.symmetric(vertical: 4),
        child: Text(
          verse.text,
          textAlign: TextAlign.center,
          textDirection: TextDirection.rtl,
          style: const TextStyle(
            fontFamily: 'Uthmani',
            fontSize: 24,
            height: 1.8,
            color: AppColors.textPrimary,
          ),
        ),
      ));
    }
    return content;
  }

  Widget _buildSurahHeader(String name) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(vertical: 8),
      margin: const EdgeInsets.symmetric(vertical: 10),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.1),
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.3), width: 1),
      ),
      child: Text(
        'سورة $name',
        textAlign: TextAlign.center,
        style: const TextStyle(
          fontFamily: 'Almarai',
          fontSize: 18,
          fontWeight: FontWeight.bold,
          color: AppColors.primary,
        ),
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../providers/quran_provider.dart';
import '../../domain/models/quran_page.dart';

// ── Mushaf color palette (matching traditional printed Mushaf) ──
const _kPageBg = Color(0xFFFFF8E1);
const _kTextColor = Color(0xFF1A1200);
const _kGold = Color(0xFFBF9B30);
const _kGoldDark = Color(0xFF8B6914);
const _kGoldLight = Color(0xFFD4AF37);
const _kHeaderTextColor = Color(0xFFFFFFFF);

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
      backgroundColor: _kPageBg,
      appBar: AppBar(
        title: const Text(
          'المصحف الشريف',
          style: TextStyle(
            fontFamily: 'Almarai',
            fontWeight: FontWeight.bold,
          ),
        ),
        centerTitle: true,
        backgroundColor: _kPageBg,
        elevation: 0,
        foregroundColor: _kGoldDark,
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
          reverse: false,
          itemBuilder: (context, index) {
            final pageNumber = index + 1;
            return _MushafPageBody(pageNumber: pageNumber);
          },
        ),
      ),
    );
  }
}

class _MushafPageBody extends ConsumerWidget {
  final int pageNumber;
  const _MushafPageBody({required this.pageNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final pageAsync = ref.watch(quranPageProvider(pageNumber));
    return pageAsync.when(
      data: (page) => _MushafPageLayout(page: page, pageNumber: pageNumber),
      loading: () => Container(
        color: _kPageBg,
        child: const Center(child: CircularProgressIndicator(color: _kGold)),
      ),
      error: (e, s) => Center(child: Text('خطأ: $e')),
    );
  }
}

// ─── Main page layout: edge-to-edge, no frames ───
class _MushafPageLayout extends StatelessWidget {
  final QuranPage page;
  final int pageNumber;

  const _MushafPageLayout({required this.page, required this.pageNumber});

  @override
  Widget build(BuildContext context) {
    return Container(
      color: _kPageBg,
      // Minimal horizontal padding only — edge to edge feel
      padding: const EdgeInsets.symmetric(horizontal: 8),
      child: Column(
        children: [
          Expanded(
            child: LayoutBuilder(
              builder: (context, constraints) {
                return _AdaptiveContent(
                  page: page,
                  maxWidth: constraints.maxWidth,
                  maxHeight: constraints.maxHeight,
                );
              },
            ),
          ),
          // Page number
          Padding(
            padding: const EdgeInsets.only(bottom: 6, top: 2),
            child: Text(
              '$pageNumber',
              style: const TextStyle(
                fontFamily: 'Uthmani',
                fontSize: 14,
                color: _kGoldDark,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

// ─── Adaptive content: binary-search optimal font size ───
class _AdaptiveContent extends StatelessWidget {
  final QuranPage page;
  final double maxWidth;
  final double maxHeight;

  const _AdaptiveContent({
    required this.page,
    required this.maxWidth,
    required this.maxHeight,
  });

  // Group verses by surah — reused in estimation and building
  ({Map<int, List<QuranVerse>> groups, List<int> order}) _groupVerses() {
    final Map<int, List<QuranVerse>> groups = {};
    final List<int> order = [];
    for (var v in page.verses) {
      if (!groups.containsKey(v.surah)) {
        groups[v.surah] = [];
        order.add(v.surah);
      }
      groups[v.surah]!.add(v);
    }
    return (groups: groups, order: order);
  }

  @override
  Widget build(BuildContext context) {
    final fontSize = _findOptimalFontSize();
    return SizedBox(
      width: maxWidth,
      height: maxHeight,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _buildWidgets(fontSize),
      ),
    );
  }

  // ── Binary search for the largest font that fits ──
  double _findOptimalFontSize() {
    double lo = 8, hi = 80, best = lo;
    for (int i = 0; i < 25; i++) {
      final mid = (lo + hi) / 2;
      if (_estimateHeight(mid) <= maxHeight) {
        best = mid;
        lo = mid + 0.25;
      } else {
        hi = mid - 0.25;
      }
    }
    return best;
  }

  // ── Height estimation using TextPainter ──
  double _estimateHeight(double fs) {
    double h = 0;
    final g = _groupVerses();

    for (var sid in g.order) {
      final verses = g.groups[sid]!;
      final first = verses.first;

      // Surah header — only on first-ayah pages
      if (first.isFirstAyah) {
        h += fs * 1.4 + 16; // header height
        // Bismillah (except surah 1 & 9)
        if (sid != 1 && sid != 9) {
          h += fs * 1.1 + 8;
        }
      }

      // Verse text height via TextPainter
      final fullText = verses.map((v) => v.text).join(' ');
      final tp = TextPainter(
        text: TextSpan(
          text: fullText,
          style: TextStyle(fontFamily: 'Uthmani', fontSize: fs, height: 1.8),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
        maxLines: 500,
      )..layout(maxWidth: maxWidth);
      h += tp.height;
      tp.dispose();
    }
    return h;
  }

  // ── Build the actual widgets ──
  List<Widget> _buildWidgets(double fs) {
    final widgets = <Widget>[];
    final g = _groupVerses();

    for (var sid in g.order) {
      final verses = g.groups[sid]!;
      final first = verses.first;

      // ── Surah header: only when this page contains ayah 1 ──
      if (first.isFirstAyah) {
        widgets.add(_SurahHeader(
          name: first.surahName,
          verseCount: first.totalVerses,
          surahNumber: sid,
          fontSize: fs,
        ));

        // ── Bismillah: once, centered, decorative ──
        if (sid != 1 && sid != 9) {
          widgets.add(Padding(
            padding: EdgeInsets.only(bottom: fs * 0.15),
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Uthmani',
                fontSize: fs * 0.85,
                height: 1.6,
                color: _kTextColor,
              ),
            ),
          ));
        }
      }

      // ── Verse text: full width, justified, edge-to-edge ──
      final fullText = verses.map((v) => v.text).join(' ');
      widgets.add(Text(
        fullText,
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
        style: TextStyle(
          fontFamily: 'Uthmani',
          fontSize: fs,
          height: 1.8,
          color: _kTextColor,
        ),
      ));
    }
    return widgets;
  }
}

// ─── Golden ornamental surah header ───
class _SurahHeader extends StatelessWidget {
  final String name;
  final int? verseCount;
  final int surahNumber;
  final double fontSize;

  const _SurahHeader({
    required this.name,
    required this.verseCount,
    required this.surahNumber,
    required this.fontSize,
  });

  @override
  Widget build(BuildContext context) {
    final hfs = (fontSize * 0.5).clamp(12.0, 18.0);
    return Container(
      width: double.infinity,
      margin: EdgeInsets.only(bottom: fontSize * 0.2, top: 2),
      padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 12),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [_kGoldDark, _kGold, _kGoldLight, _kGold, _kGoldDark],
          stops: [0.0, 0.2, 0.5, 0.8, 1.0],
        ),
        borderRadius: BorderRadius.circular(6),
        border: Border.all(color: _kGoldDark, width: 1.2),
        boxShadow: [
          BoxShadow(
            color: _kGold.withValues(alpha: 0.3),
            blurRadius: 4,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Row(
        children: [
          // Surah number
          Container(
            width: hfs * 1.8,
            height: hfs * 1.8,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: _kHeaderTextColor, width: 1),
            ),
            alignment: Alignment.center,
            child: Text(
              '$surahNumber',
              style: TextStyle(
                fontFamily: 'Almarai',
                fontSize: hfs * 0.7,
                fontWeight: FontWeight.bold,
                color: _kHeaderTextColor,
              ),
            ),
          ),
          // Surah name — centered
          Expanded(
            child: Text(
              'سورة $name',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Almarai',
                fontSize: hfs,
                fontWeight: FontWeight.bold,
                color: _kHeaderTextColor,
              ),
            ),
          ),
          // Ayah count
          if (verseCount != null)
            Text(
              '$verseCount آية',
              style: TextStyle(
                fontFamily: 'Almarai',
                fontSize: hfs * 0.75,
                color: _kHeaderTextColor.withValues(alpha: 0.9),
              ),
            ),
        ],
      ),
    );
  }
}

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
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

// Bismillah text to strip from the beginning of first ayah
const _kBismillahPrefix = 'بِسْمِ اللَّهِ الرَّحْمَـٰنِ الرَّحِيمِ';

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
    // Fullscreen immersive mode
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    _pageController.dispose();
    // Restore system UI on exit
    SystemChrome.setEnabledSystemUIMode(
      SystemUiMode.manual,
      overlays: SystemUiOverlay.values,
    );
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: _kPageBg,
      // No AppBar — fullscreen reading
      body: SafeArea(
        top: false,
        bottom: false,
        child: Stack(
          children: [
            Directionality(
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
            // Back button overlay (top-right for RTL)
            Positioned(
              top: MediaQuery.of(context).padding.top + 4,
              left: 8,
              child: GestureDetector(
                onTap: () => Navigator.of(context).pop(),
                child: Container(
                  width: 36,
                  height: 36,
                  decoration: BoxDecoration(
                    color: _kPageBg.withValues(alpha: 0.85),
                    shape: BoxShape.circle,
                    boxShadow: [
                      BoxShadow(
                        color: Colors.black.withValues(alpha: 0.1),
                        blurRadius: 4,
                      ),
                    ],
                  ),
                  child: const Icon(
                    Icons.arrow_back_ios_new,
                    size: 16,
                    color: _kGoldDark,
                  ),
                ),
              ),
            ),
          ],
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

// ─── Main page layout: true edge-to-edge, no bars ───
class _MushafPageLayout extends StatelessWidget {
  final QuranPage page;
  final int pageNumber;

  const _MushafPageLayout({required this.page, required this.pageNumber});

  @override
  Widget build(BuildContext context) {
    final topPad = MediaQuery.of(context).padding.top;
    final bottomPad = MediaQuery.of(context).padding.bottom;

    return Container(
      color: _kPageBg,
      // Minimal padding — just enough to avoid notch/status bar
      padding: EdgeInsets.only(
        left: 6,
        right: 6,
        top: topPad + 2,
        bottom: bottomPad + 2,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          return _AdaptiveContent(
            page: page,
            pageNumber: pageNumber,
            maxWidth: constraints.maxWidth,
            maxHeight: constraints.maxHeight,
          );
        },
      ),
    );
  }
}

// ─── Adaptive content: binary-search optimal font size ───
class _AdaptiveContent extends StatelessWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;

  const _AdaptiveContent({
    required this.page,
    required this.pageNumber,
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

  /// Strip the Bismillah prefix from the first ayah text if present
  String _stripBismillah(String text) {
    final trimmed = text.trimLeft();
    if (trimmed.startsWith(_kBismillahPrefix)) {
      final rest = trimmed.substring(_kBismillahPrefix.length).trimLeft();
      return rest;
    }
    return text;
  }

  @override
  Widget build(BuildContext context) {
    final fontSize = _findOptimalFontSize();
    return SizedBox(
      width: maxWidth,
      height: maxHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _buildWidgets(fontSize),
      ),
    );
  }

  // ── Binary search for the largest font that fits ──
  double _findOptimalFontSize() {
    double lo = 8, hi = 80, best = lo;
    for (int i = 0; i < 30; i++) {
      final mid = (lo + hi) / 2;
      if (_estimateHeight(mid) <= maxHeight) {
        best = mid;
        lo = mid + 0.1;
      } else {
        hi = mid - 0.1;
      }
    }
    return best;
  }

  // ── Height estimation using TextPainter ──
  double _estimateHeight(double fs) {
    double h = 0;
    final g = _groupVerses();
    final textStyle = TextStyle(
      fontFamily: 'Uthmani',
      fontSize: fs,
      height: 1.75,
      fontWeight: FontWeight.w700,
    );

    for (var sid in g.order) {
      final verses = g.groups[sid]!;
      final first = verses.first;

      // Surah header — only on first-ayah pages
      if (first.isFirstAyah) {
        h += fs * 1.3 + 12; // header height
        // Bismillah (except surah 1 & 9)
        if (sid != 1 && sid != 9) {
          h += fs * 1.0 + 4;
        }
      }

      // Build verse text — strip bismillah from first ayah if it has a header
      final verseTexts = <String>[];
      for (var v in verses) {
        var text = v.text;
        if (v.isFirstAyah && sid != 1 && sid != 9) {
          text = _stripBismillah(text);
        }
        verseTexts.add(text);
      }
      final fullText = verseTexts.join(' ');

      final tp = TextPainter(
        text: TextSpan(text: fullText, style: textStyle),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
        maxLines: 500,
      )..layout(maxWidth: maxWidth);
      h += tp.height;
      tp.dispose();
    }

    // Page number at bottom
    h += 18;

    return h;
  }

  // ── Build the actual widgets ──
  List<Widget> _buildWidgets(double fs) {
    final widgets = <Widget>[];
    final g = _groupVerses();
    final textStyle = TextStyle(
      fontFamily: 'Uthmani',
      fontSize: fs,
      height: 1.75,
      color: _kTextColor,
      fontWeight: FontWeight.w700,
    );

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
            padding: EdgeInsets.only(bottom: fs * 0.08),
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Uthmani',
                fontSize: fs * 0.82,
                height: 1.5,
                color: _kTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ));
        }
      }

      // ── Verse text: full width, justified, edge-to-edge ──
      // Strip bismillah from first ayah text if header is shown
      final verseTexts = <String>[];
      for (var v in verses) {
        var text = v.text;
        if (v.isFirstAyah && sid != 1 && sid != 9) {
          text = _stripBismillah(text);
        }
        verseTexts.add(text);
      }
      final fullText = verseTexts.join(' ');

      // Build styled spans with ornamental verse markers
      final spans = _buildStyledSpans(fullText, textStyle, fs);
      widgets.add(RichText(
        text: TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      ));
    }

    // Fill remaining space then page number at bottom
    widgets.add(const Spacer());
    widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 2),
      child: Text(
        '$pageNumber',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Uthmani',
          fontSize: 13,
          color: _kGoldDark.withValues(alpha: 0.7),
        ),
      ),
    ));

    return widgets;
  }

  // ── Parse text and style verse-end markers with gold ornamental color ──
  List<TextSpan> _buildStyledSpans(String text, TextStyle baseStyle, double fs) {
    final spans = <TextSpan>[];
    // Match the end-of-ayah marker ۝ (U+06DD) followed by Arabic-Indic digits
    final regex = RegExp(r'\u06DD[\u0660-\u0669]+');
    int lastEnd = 0;

    for (final match in regex.allMatches(text)) {
      // Add text before this marker
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: baseStyle,
        ));
      }
      // Add the verse marker with ornamental gold styling
      spans.add(TextSpan(
        text: match.group(0),
        style: baseStyle.copyWith(
          color: _kGoldDark,
          fontSize: fs * 0.95,
        ),
      ));
      lastEnd = match.end;
    }

    // Add remaining text after last marker
    if (lastEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastEnd),
        style: baseStyle,
      ));
    }

    return spans;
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
      margin: EdgeInsets.only(bottom: fontSize * 0.15, top: 2),
      padding: const EdgeInsets.symmetric(vertical: 5, horizontal: 10),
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
          // Surah number ornament
          _OrnamentalNumber(number: surahNumber, size: hfs * 1.8),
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
          // Ayah count ornament
          if (verseCount != null)
            _OrnamentalNumber(number: verseCount!, size: hfs * 1.8, showLabel: true),
        ],
      ),
    );
  }
}

// ─── Ornamental number circle with decorative border ───
class _OrnamentalNumber extends StatelessWidget {
  final int number;
  final double size;
  final bool showLabel;

  const _OrnamentalNumber({
    required this.number,
    required this.size,
    this.showLabel = false,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        border: Border.all(color: _kHeaderTextColor.withValues(alpha: 0.8), width: 1),
      ),
      alignment: Alignment.center,
      child: Text(
        '$number',
        style: TextStyle(
          fontFamily: 'Almarai',
          fontSize: size * 0.38,
          fontWeight: FontWeight.bold,
          color: _kHeaderTextColor,
        ),
      ),
    );
  }
}

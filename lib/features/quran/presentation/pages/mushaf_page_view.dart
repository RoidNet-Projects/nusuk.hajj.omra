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

// ── Shared diacritics regex (compiled once) ──
final _diacriticsRegex = RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06DC]');
final _verseEndRegex = RegExp(r'\u06DD[\u0660-\u0669]+');

// ── Font size cache and warmer state ──
final Map<String, double> _fontSizeCache = {};
bool _isWarmerRunning = false;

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
    final initAsync = ref.watch(quranInitProvider);
    
    return Scaffold(
      backgroundColor: _kPageBg,
      body: SafeArea(
        child: initAsync.when(
          data: (_) => Directionality(
            textDirection: TextDirection.rtl,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Once we have constraints, we can warm up the cache for all pages
                _startCacheWarmer(constraints.maxWidth - 8, constraints.maxHeight);
                
                return PageView.builder(
                  controller: _pageController,
                  itemCount: 604,
                  reverse: false,
                  itemBuilder: (context, index) {
                    final pageNumber = index + 1;
                    return _MushafPageBody(
                      pageNumber: pageNumber,
                      maxWidth: constraints.maxWidth - 8,
                      maxHeight: constraints.maxHeight,
                    );
                  },
                );
              },
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator(color: _kGold)),
          error: (e, s) => Center(child: Text('خطأ: $e')),
        ),
      ),
    );
  }

  void _startCacheWarmer(double maxWidth, double maxHeight) async {
    if (_isWarmerRunning) return;
    _isWarmerRunning = true;
    
    // Give some time for the first page to render smoothly
    await Future.delayed(const Duration(milliseconds: 500));
    
    for (int p = 1; p <= 604; p++) {
      final cacheKey = '$p-${maxWidth.toInt()}-${maxHeight.toInt()}';
      if (!_fontSizeCache.containsKey(cacheKey)) {
        try {
          final page = ref.read(quranPageSyncProvider(p));
          _calculateOptimalFontSize(page, p, maxWidth, maxHeight);
        } catch (_) {}
        
        // Yield to UI thread every few pages
        if (p % 8 == 0) {
          await Future.delayed(Duration.zero);
        }
      }
    }
  }
}

class _MushafPageBody extends ConsumerWidget {
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;
  
  const _MushafPageBody({
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
  });

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final page = ref.watch(quranPageSyncProvider(pageNumber));
    return _MushafPageLayout(
      page: page, 
      pageNumber: pageNumber,
      maxWidth: maxWidth,
      maxHeight: maxHeight,
    );
  }
}

// ─── Main page layout: edge-to-edge ───
class _MushafPageLayout extends StatelessWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;

  const _MushafPageLayout({
    required this.page, 
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
  });

  @override
  Widget build(BuildContext context) {
    return RepaintBoundary(
      child: Container(
        color: _kPageBg,
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: _AdaptiveContent(
          page: page,
          pageNumber: pageNumber,
          maxWidth: maxWidth,
          maxHeight: maxHeight,
        ),
      ),
    );
  }
}

// ─── Adaptive content with cached font sizing ───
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

  // Group verses by surah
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

  /// Strip the Bismillah prefix from the first ayah text.
  String _stripBismillah(String text) {
    final trimmed = text.trimLeft();
    if (!trimmed.startsWith('بِ') && !trimmed.startsWith('ب')) return text;

    final words = trimmed.split(' ');
    if (words.length < 4) return text;

    final String stripped = _removeDiacritics(words.take(4).join(' '));
    if (stripped == 'بسم الله الرحمـن الرحيم' ||
        stripped == 'بسم الله الرحمن الرحيم') {
      final rest = words.skip(4).join(' ').trimLeft();
      return rest;
    }
    return text;
  }

  String _removeDiacritics(String text) {
    return text.replaceAll(_diacriticsRegex, '');
  }

  /// Pre-compute the verse texts for a surah group (used by both estimation and building)
  String _buildFullText(List<QuranVerse> verses, int sid) {
    final buf = StringBuffer();
    for (var i = 0; i < verses.length; i++) {
      if (i > 0) buf.write(' ');
      var text = verses[i].text;
      if (verses[i].isFirstAyah && sid != 1 && sid != 9) {
        text = _stripBismillah(text);
      }
      buf.write(text);
    }
    return buf.toString();
  }

  @override
  Widget build(BuildContext context) {
    final cacheKey = '$pageNumber-${maxWidth.toInt()}-${maxHeight.toInt()}';
    double fontSize = _fontSizeCache[cacheKey] ?? _calculateOptimalFontSize(page, pageNumber, maxWidth, maxHeight);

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

      // ── Surah header ──
      if (first.isFirstAyah) {
        widgets.add(_SurahHeader(
          name: first.surahName,
          verseCount: first.totalVerses,
          surahNumber: sid,
          fontSize: fs,
        ));

        // ── Bismillah ──
        if (sid != 1 && sid != 9) {
          widgets.add(Padding(
            padding: EdgeInsets.only(bottom: fs * 0.05),
            child: Text(
              'بِسْمِ ٱللَّهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Uthmani',
                fontSize: fs * 0.82,
                height: 1.4,
                color: _kTextColor,
                fontWeight: FontWeight.w700,
              ),
            ),
          ));
        }
      }

      // ── Verse text with last-line justification trick ──
      final fullText = _buildFullText(verses, sid);
      final spans = _buildStyledSpans(fullText, textStyle, fs);

      // Append invisible kashidas to force justification. 80 is enough for most screens.
      spans.add(TextSpan(
        text: ' ' + ('ـ' * 80),
        style: const TextStyle(fontSize: 1, height: 0.01, color: Colors.transparent),
      ));

      widgets.add(RichText(
        text: TextSpan(children: spans),
        textAlign: TextAlign.justify,
        textDirection: TextDirection.rtl,
      ));
    }

    // Page number at bottom
    widgets.add(const Spacer());
    widgets.add(Padding(
      padding: const EdgeInsets.only(bottom: 1),
      child: Text(
        '$pageNumber',
        textAlign: TextAlign.center,
        style: TextStyle(
          fontFamily: 'Uthmani',
          fontSize: 12,
          color: _kGoldDark.withValues(alpha: 0.6),
        ),
      ),
    ));

    return widgets;
  }

  // ── Parse text and style verse-end markers ──
  List<TextSpan> _buildStyledSpans(String text, TextStyle baseStyle, double fs) {
    final spans = <TextSpan>[];
    int lastEnd = 0;

    for (final match in _verseEndRegex.allMatches(text)) {
      if (match.start > lastEnd) {
        spans.add(TextSpan(
          text: text.substring(lastEnd, match.start),
          style: baseStyle,
        ));
      }
      spans.add(TextSpan(
        text: match.group(0),
        style: baseStyle.copyWith(
          color: _kGoldDark,
          fontSize: fs * 0.95,
        ),
      ));
      lastEnd = match.end;
    }

    if (lastEnd < text.length) {
      spans.add(TextSpan(
        text: text.substring(lastEnd),
        style: baseStyle,
      ));
    }

    return spans;
  }
}

// ── Shared logic for layout calculation ──
double _calculateOptimalFontSize(QuranPage page, int pageNumber, double maxWidth, double maxHeight) {
  final cacheKey = '$pageNumber-${maxWidth.toInt()}-${maxHeight.toInt()}';
  
  // Grouping and text preparation
  final Map<int, List<QuranVerse>> groups = {};
  final List<int> order = [];
  for (var v in page.verses) {
    if (!groups.containsKey(v.surah)) {
      groups[v.surah] = [];
      order.add(v.surah);
    }
    groups[v.surah]!.add(v);
  }
  
  final surahTexts = <int, String>{};
  for (var sid in order) {
    final buf = StringBuffer();
    final verses = groups[sid]!;
    for (var i = 0; i < verses.length; i++) {
      if (i > 0) buf.write(' ');
      var text = verses[i].text;
      if (verses[i].isFirstAyah && sid != 1 && sid != 9) {
        text = _stripBismillahInternal(text);
      }
      buf.write(text);
    }
    surahTexts[sid] = buf.toString();
  }

  // Initial guess
  double guess = 35.0;
  if (_fontSizeCache.isNotEmpty) {
    // Try to find the closest previous page for a better guess
    for (int p = pageNumber - 1; p >= 1; p--) {
      final k = '$p-${maxWidth.toInt()}-${maxHeight.toInt()}';
      if (_fontSizeCache.containsKey(k)) {
        guess = _fontSizeCache[k]!;
        break;
      }
    }
  } else {
    guess = maxHeight / 22.0; 
  }

  double lo = guess - 10, hi = guess + 10;
  lo = lo.clamp(8.0, 80.0);
  hi = hi.clamp(8.0, 80.0);

  // Fast bounds finding
  while (_estimateHeightInternal(lo, order, groups, surahTexts, maxWidth) > maxHeight && lo > 8) {
    hi = lo;
    lo -= 5;
  }
  while (_estimateHeightInternal(hi, order, groups, surahTexts, maxWidth) <= maxHeight && hi < 80) {
    lo = hi;
    hi += 5;
  }

  // Final binary search (4 iterations is enough for 0.6px precision in a 10px range)
  double best = lo;
  for (int i = 0; i < 4; i++) {
    final mid = (lo + hi) / 2;
    if (_estimateHeightInternal(mid, order, groups, surahTexts, maxWidth) <= maxHeight) {
      best = mid;
      lo = mid;
    } else {
      hi = mid;
    }
  }

  _fontSizeCache[cacheKey] = best;
  return best;
}

double _estimateHeightInternal(
  double fs,
  List<int> order,
  Map<int, List<QuranVerse>> groups,
  Map<int, String> surahTexts,
  double maxWidth,
) {
  double h = 0;
  final textStyle = TextStyle(
    fontFamily: 'Uthmani',
    fontSize: fs,
    height: 1.75,
    fontWeight: FontWeight.w700,
  );

  for (var sid in order) {
    final verses = groups[sid]!;
    if (verses.first.isFirstAyah) {
      h += fs * 1.2 + 10; // Header height
      if (sid != 1 && sid != 9) h += fs * 0.9 + 2; // Bismillah
    }

    final fullText = surahTexts[sid]!;
    final tp = TextPainter(
      text: TextSpan(
        children: [
          TextSpan(text: fullText, style: textStyle),
          // 80 kashidas for estimation too
          TextSpan(text: ' ' + ('ـ' * 80), style: const TextStyle(fontSize: 1, height: 0.01)),
        ],
      ),
      textDirection: TextDirection.rtl,
      textAlign: TextAlign.justify,
      maxLines: 50,
    )..layout(maxWidth: maxWidth);
    h += tp.height;
    tp.dispose();
  }
  return h + 16;
}

String _stripBismillahInternal(String text) {
  final trimmed = text.trimLeft();
  if (!trimmed.startsWith('بِ') && !trimmed.startsWith('ب')) return text;
  final words = trimmed.split(' ');
  if (words.length < 4) return text;
  final String stripped = words.take(4).join(' ').replaceAll(RegExp(r'[\u064B-\u0652\u0670\u06D6-\u06DC]'), '');
  if (stripped == 'بسم الله الرحمـن الرحيم' || stripped == 'بسم الله الرحمن الرحيم') {
    return words.skip(4).join(' ').trimLeft();
  }
  return text;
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
      margin: EdgeInsets.only(bottom: fontSize * 0.1, top: 1),
      padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 10),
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
          _OrnamentalNumber(number: surahNumber, size: hfs * 1.8),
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
          if (verseCount != null)
            _OrnamentalNumber(number: verseCount!, size: hfs * 1.8),
        ],
      ),
    );
  }
}

class _OrnamentalNumber extends StatelessWidget {
  final int number;
  final double size;

  const _OrnamentalNumber({
    required this.number,
    required this.size,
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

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

// ── Shared verse-end regex (compiled once) ──
final _verseEndRegex = RegExp(r'\u06DD[\u0660-\u0669]+');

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
            textDirection: TextDirection.ltr,
            child: LayoutBuilder(
              builder: (context, constraints) {
                // Read repository once — pages are cached internally.
                final repository = ref.read(quranRepositoryProvider);
                return PageView.builder(
                  controller: _pageController,
                  itemCount: 604,
                  reverse: true,
                  itemBuilder: (context, index) {
                    final pageNumber = index + 1;
                    final page = repository.getPageSync(pageNumber);
                    return _MushafPageBody(
                      page: page,
                      pageNumber: pageNumber,
                      maxWidth: constraints.maxWidth - 8,
                      maxHeight: constraints.maxHeight,
                      pageController: _pageController,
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
}

// ─── Page body: kept alive, no Riverpod, builds ONCE ───
class _MushafPageBody extends StatefulWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;
  final PageController pageController;

  const _MushafPageBody({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
    required this.pageController,
  });

  @override
  State<_MushafPageBody> createState() => _MushafPageBodyState();
}

class _MushafPageBodyState extends State<_MushafPageBody>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    return _MushafPageLayout(
      page: widget.page,
      pageNumber: widget.pageNumber,
      maxWidth: widget.maxWidth,
      maxHeight: widget.maxHeight,
      pageController: widget.pageController,
    );
  }
}

// ─── Main page layout: edge-to-edge ───
class _MushafPageLayout extends StatelessWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;
  final PageController pageController;

  const _MushafPageLayout({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
    required this.pageController,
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
          pageController: pageController,
        ),
      ),
    );
  }
}

// ─── Adaptive content with cached widget computation ───
class _AdaptiveContent extends StatefulWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;
  final PageController pageController;

  const _AdaptiveContent({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
    required this.pageController,
  });

  @override
  State<_AdaptiveContent> createState() => _AdaptiveContentState();
}

class _AdaptiveContentState extends State<_AdaptiveContent> {
  /// Pre-computed widget list — built once in initState, never recomputed.
  late final List<Widget> _cachedWidgets;

  @override
  void initState() {
    super.initState();
    _cachedWidgets = _computeWidgets();
  }

  // ── Responsive font size based on screen height ──
  double _computeFontSize() {
    // Base: screen height / 30 → slightly smaller, adapts to any screen.
    var fs = (widget.maxHeight / 30).clamp(18.0, 24.0);
    // Pages 1-2 (Al-Fatiha + start of Al-Baqarah): 15% larger.
    if (widget.pageNumber <= 2) {
      fs = (fs * 1.15).clamp(20.0, 26.0);
    }
    return fs;
  }

  // ── Group verses by surah ──
  ({Map<int, List<QuranVerse>> groups, List<int> order}) _groupVerses() {
    final Map<int, List<QuranVerse>> groups = {};
    final List<int> order = [];
    for (var v in widget.page.verses) {
      if (!groups.containsKey(v.surah)) {
        groups[v.surah] = [];
        order.add(v.surah);
      }
      groups[v.surah]!.add(v);
    }
    return (groups: groups, order: order);
  }

  /// Concatenate verse texts, optionally skipping the first N words.
  String _buildFullText(List<QuranVerse> verses, {int skipFirstNWords = 0}) {
    final buf = StringBuffer();
    for (var i = 0; i < verses.length; i++) {
      if (i > 0) buf.write(' ');
      if (i == 0 && skipFirstNWords > 0) {
        final words = verses[i].text.trimLeft().split(' ');
        if (words.length > skipFirstNWords) {
          buf.write(words.skip(skipFirstNWords).join(' ').trimLeft());
        }
      } else {
        buf.write(verses[i].text);
      }
    }
    return buf.toString();
  }

  /// One-time computation — runs only in initState.
  List<Widget> _computeWidgets() {
    final widgets = <Widget>[];
    final g = _groupVerses();
    final fs = _computeFontSize();
    final textStyle = TextStyle(
      fontFamily: 'Uthmani',
      fontSize: fs,
      height: 1.35,
      color: _kTextColor,
      fontWeight: FontWeight.w700,
    );

    for (var sid in g.order) {
      final verses = g.groups[sid]!;
      final first = verses.first;
      final bool hasBismillah = first.isFirstAyah && sid != 1 && sid != 9;

      // ── Surah header ──
      if (first.isFirstAyah) {
        widgets.add(_SurahHeader(
          name: first.surahName,
          verseCount: first.totalVerses,
          surahNumber: sid,
          fontSize: fs,
        ));
      }

      // ── Bismillah: extracted from source text, no regex needed ──
      int skipWords = 0;
      if (hasBismillah) {
        final words = first.text.trimLeft().split(' ');
        if (words.length >= 4) {
          skipWords = 4;
          widgets.add(Padding(
            padding: EdgeInsets.only(bottom: fs * 0.05),
            child: Text(
              words.take(4).join(' '),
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

      // ── Verse text (skip Bismillah words from first ayah) ──
      final fullText = _buildFullText(verses, skipFirstNWords: skipWords);
      final spans = _buildStyledSpans(fullText, textStyle, fs);

      widgets.add(RichText(
        text: TextSpan(children: spans),
        textAlign: TextAlign.center,
        textDirection: TextDirection.rtl,
      ));
    }

    // Page number + navigation arrows at bottom
    widgets.add(const Spacer());
    widgets.add(_BottomNavBar(
      pageNumber: widget.pageNumber,
      pageController: widget.pageController,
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

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.maxWidth,
      height: widget.maxHeight,
      child: Column(
        mainAxisSize: MainAxisSize.max,
        mainAxisAlignment: MainAxisAlignment.start,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: _cachedWidgets,
      ),
    );
  }
}

// ─── Bottom navigation bar: arrows + page number ───
class _BottomNavBar extends StatelessWidget {
  final int pageNumber;
  final PageController pageController;

  const _BottomNavBar({
    required this.pageNumber,
    required this.pageController,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
      child: Row(
        children: [
          // Next page (left in RTL reading, but PageView is LTR+reverse)
          _NavArrow(
            icon: Icons.chevron_left,
            onTap: pageNumber < 604
                ? () => pageController.animateToPage(
                      pageNumber, // index = pageNumber (0-based already offset)
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                    )
                : null,
          ),
          const Spacer(),
          Text(
            '$pageNumber',
            textAlign: TextAlign.center,
            style: TextStyle(
              fontFamily: 'Uthmani',
              fontSize: 12,
              color: _kGoldDark.withValues(alpha: 0.6),
            ),
          ),
          const Spacer(),
          // Previous page
          _NavArrow(
            icon: Icons.chevron_right,
            onTap: pageNumber > 1
                ? () => pageController.animateToPage(
                      pageNumber - 2, // index = pageNumber - 2 (0-based)
                      duration: const Duration(milliseconds: 250),
                      curve: Curves.easeInOut,
                    )
                : null,
          ),
        ],
      ),
    );
  }
}

class _NavArrow extends StatelessWidget {
  final IconData icon;
  final VoidCallback? onTap;

  const _NavArrow({required this.icon, this.onTap});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.opaque,
      onTap: onTap,
      child: Opacity(
        opacity: onTap != null ? 1.0 : 0.2,
        child: Icon(icon, size: 22, color: _kGoldDark),
      ),
    );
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

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import '../providers/quran_provider.dart';
import '../../domain/models/quran_page.dart';

// ── Mushaf color palette (Green & Cream theme) ──
const _kPageBg = Color(0xFFFCF9F1);
const _kTextColor = Color(0xFF1B261D);
const _kGreenPrimary = Color(0xFF155E27);
const _kGreenAccent = Color(0xFF2E7D32);
const _kGreenLight = Color(0xFF4CAF50);
const _kHeaderTextColor = Color(0xFFFFFFFF);

// ── Shared verse-end regex ──
final _verseEndRegex = RegExp(r'\u06DD[\u0660-\u0669]+');

class MushafPageView extends ConsumerStatefulWidget {
  final int initialPage;

  const MushafPageView({super.key, required this.initialPage});

  @override
  ConsumerState<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends ConsumerState<MushafPageView> {
  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener = ItemPositionsListener.create();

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
                final repository = ref.read(quranRepositoryProvider);
                return ScrollablePositionedList.builder(
                  itemScrollController: _itemScrollController,
                  itemPositionsListener: _itemPositionsListener,
                  initialScrollIndex: widget.initialPage - 1,
                  itemCount: 604,
                  physics: const BouncingScrollPhysics(),
                  itemBuilder: (context, index) {
                    final pageNumber = index + 1;
                    final page = repository.getPageSync(pageNumber);
                    return _MushafPageBody(
                      page: page,
                      pageNumber: pageNumber,
                      maxWidth: constraints.maxWidth - 20,
                      maxHeight: constraints.maxHeight,
                    );
                  },
                );
              },
            ),
          ),
          loading: () => const Center(child: CircularProgressIndicator(color: _kGreenPrimary)),
          error: (e, s) => Center(child: Text('خطأ: $e')),
        ),
      ),
    );
  }
}

class _MushafPageBody extends StatefulWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;

  const _MushafPageBody({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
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
    return Container(
      width: double.infinity,
      decoration: const BoxDecoration(
        color: _kPageBg,
        border: Border(bottom: BorderSide(color: Color(0xFFE0E0E0), width: 0.5)),
      ),
      padding: const EdgeInsets.symmetric(vertical: 20, horizontal: 10),
      child: _AdaptiveContent(
        page: widget.page,
        pageNumber: widget.pageNumber,
        maxWidth: widget.maxWidth,
        maxHeight: widget.maxHeight,
      ),
    );
  }
}

class _AdaptiveContent extends StatefulWidget {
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

  @override
  State<_AdaptiveContent> createState() => _AdaptiveContentState();
}

class _AdaptiveContentState extends State<_AdaptiveContent> {
  late final List<Widget> _cachedWidgets;

  @override
  void initState() {
    super.initState();
    _cachedWidgets = _computeWidgets();
  }

  double _computeFontSize() {
    // Increased font size for better readability as requested
    var fs = (widget.maxHeight / 26).clamp(22.0, 28.0);
    if (widget.pageNumber <= 2) {
      fs = (fs * 1.2).clamp(26.0, 32.0);
    }
    return fs;
  }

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

  List<Widget> _computeWidgets() {
    final widgets = <Widget>[];
    final g = _groupVerses();
    final fs = _computeFontSize();
    final textStyle = TextStyle(
      fontFamily: 'Uthmani',
      fontSize: fs,
      height: 1.6,
      color: _kTextColor,
      fontWeight: FontWeight.bold,
    );

    for (var sid in g.order) {
      final verses = g.groups[sid]!;
      final first = verses.first;
      final bool hasBismillah = first.isFirstAyah && sid != 1 && sid != 9;

      if (first.isFirstAyah) {
        widgets.add(_SurahHeader(
          name: first.surahName,
          verseCount: first.totalVerses,
          surahNumber: sid,
          fontSize: fs,
        ));
      }

      int skipWords = 0;
      if (hasBismillah) {
        final words = first.text.trimLeft().split(' ');
        if (words.length >= 4) {
          skipWords = 4;
          widgets.add(Padding(
            padding: const EdgeInsets.symmetric(vertical: 15),
            child: Text(
              words.take(4).join(' '),
              textAlign: TextAlign.center,
              style: TextStyle(
                fontFamily: 'Uthmani',
                fontSize: fs * 0.9,
                color: _kGreenPrimary,
                fontWeight: FontWeight.bold,
              ),
            ),
          ));
        }
      }

      final fullText = _buildFullText(verses, skipFirstNWords: skipWords);
      final spans = _buildStyledSpans(fullText, textStyle, fs);

      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: RichText(
          text: TextSpan(children: spans),
          textAlign: TextAlign.justify,
          textDirection: TextDirection.rtl,
        ),
      ));
    }

    widgets.add(const SizedBox(height: 30));
    widgets.add(_PageNumberFooter(pageNumber: widget.pageNumber));

    return widgets;
  }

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
        text: ' ${match.group(0)} ',
        style: baseStyle.copyWith(
          color: _kGreenAccent,
          fontSize: fs * 0.85,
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
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: _cachedWidgets,
    );
  }
}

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
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20, top: 10),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: _kGreenPrimary,
        borderRadius: BorderRadius.circular(12),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          _InfoBadge(label: 'رقمها', value: '$surahNumber'),
          Text(
            'سورة $name',
            style: const TextStyle(
              fontFamily: 'Almarai',
              fontSize: 20,
              fontWeight: FontWeight.w800,
              color: _kHeaderTextColor,
            ),
          ),
          if (verseCount != null) _InfoBadge(label: 'آياتها', value: '$verseCount'),
        ],
      ),
    );
  }
}

class _InfoBadge extends StatelessWidget {
  final String label;
  final String value;

  const _InfoBadge({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: TextStyle(
            fontFamily: 'Almarai',
            fontSize: 10,
            color: _kHeaderTextColor.withValues(alpha: 0.8),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
            fontFamily: 'Almarai',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: _kHeaderTextColor,
          ),
        ),
      ],
    );
  }
}

class _PageNumberFooter extends StatelessWidget {
  final int pageNumber;

  const _PageNumberFooter({required this.pageNumber});

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 8),
        decoration: BoxDecoration(
          border: Border.all(color: _kGreenPrimary.withValues(alpha: 0.3)),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Text(
          'صفحة $pageNumber',
          style: const TextStyle(
            fontFamily: 'Almarai',
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: _kGreenPrimary,
          ),
        ),
      ),
    );
  }
}


import 'package:flutter/material.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import 'package:scrollable_positioned_list/scrollable_positioned_list.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/quran_provider.dart';
import '../providers/bookmarks_provider.dart';
import '../providers/mutashabihat_provider.dart';
import '../providers/tafsir_provider.dart';
import '../providers/audio_provider.dart';
import '../../domain/models/quran_page.dart';
import '../widgets/mutashabihat_bottom_sheet.dart';
import '../widgets/tafsir_bottom_sheet.dart';
import '../widgets/audio_mini_player.dart';

// ── Mushaf color palette (Green & Cream theme) ──
const _kPageBg = Color(0xFFFCF9F1);
const _kTextColor = Color(0xFF1B261D);
const _kGreenPrimary = Color(0xFF155E27);
const _kGreenAccent = Color(0xFF2E7D32);
const _kHeaderTextColor = Color(0xFFFFFFFF);

// ── Shared verse-end regex ──
final _verseEndRegex = RegExp(r'\u06DD[\u0660-\u0669]+');

class MushafPageView extends StatefulWidget {
  final int initialPage;

  const MushafPageView({super.key, required this.initialPage});

  @override
  State<MushafPageView> createState() => _MushafPageViewState();
}

class _MushafPageViewState extends State<MushafPageView> {
  final ItemScrollController _itemScrollController = ItemScrollController();
  final ItemPositionsListener _itemPositionsListener = ItemPositionsListener.create();
  late int _currentPage;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _itemPositionsListener.itemPositions.addListener(_updateCurrentPage);
  }

  @override
  void dispose() {
    _itemPositionsListener.itemPositions.removeListener(_updateCurrentPage);
    super.dispose();
  }

  /// الانتقال إلى صفحة آية محددة (يُستخدم للقفز من آية متشابهة).
  void _jumpToAyah(int surah, int ayah) {
    final quranProvider = context.read<QuranProvider>();
    final page = quranProvider.repository.findPageForAyah(surah, ayah);
    if (page == null) return;
    _itemScrollController.scrollTo(
      index: page - 1,
      duration: const Duration(milliseconds: 400),
    );
  }

  /// يعرض رسالة سريعة عند تبديل الميزات
  void _showToggleSnack(
    BuildContext context,
    String message, {
    Duration duration = const Duration(seconds: 2),
  }) {
    ScaffoldMessenger.of(context).clearSnackBars();
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(
          message,
          textAlign: TextAlign.center,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        duration: duration,
        backgroundColor: AppColors.primary,
      ),
    );
  }

  void _updateCurrentPage() {
    if (_itemPositionsListener.itemPositions.value.isNotEmpty) {
      final positions = _itemPositionsListener.itemPositions.value;
      int minIndex = positions.map((p) => p.index).reduce((a, b) => a < b ? a : b);
      final page = minIndex + 1;
      if (page != _currentPage && page >= 1 && page <= 604) {
        setState(() {
          _currentPage = page;
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = Provider.of<QuranProvider>(context);
    final bookmarksProvider = Provider.of<BookmarksProvider>(context);
    final mutashabihatProvider = Provider.of<MutashabihatProvider>(context);
    final tafsirProvider = Provider.of<TafsirProvider>(context);
    final isBookmarked = bookmarksProvider.isBookmarked(_currentPage);
    final isMutashabihatEnabled = mutashabihatProvider.isEnabled;
    final isTafsirEnabled = tafsirProvider.isEnabled;
    final audioProvider = context.watch<AudioProvider>();
    final isListeningEnabled = audioProvider.isListeningEnabled;

    return Scaffold(
      backgroundColor: _kPageBg,
      appBar: AppBar(
        title: const Text(
          'القرآن',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
        elevation: 0,
        centerTitle: true,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: () => Navigator.pop(context),
        ),
        actions: [
          IconButton(
            icon: Icon(
              isMutashabihatEnabled ? Icons.auto_awesome : Icons.auto_awesome_outlined,
              color: isMutashabihatEnabled ? const Color(0xFFFFC107) : Colors.white70,
            ),
            onPressed: () async {
              await mutashabihatProvider.toggle();
              if (context.mounted) {
                _showToggleSnack(
                  context,
                  mutashabihatProvider.isEnabled
                      ? 'تم تفعيل ميزة المتشابهات'
                      : 'تم إلغاء ميزة المتشابهات',
                );
              }
            },
            tooltip: isMutashabihatEnabled
                ? 'إلغاء المتشابهات'
                : 'تفعيل المتشابهات',
          ),
          IconButton(
            icon: Icon(
              isTafsirEnabled ? Icons.menu_book : Icons.menu_book_outlined,
              color: isTafsirEnabled ? const Color(0xFFFFC107) : Colors.white70,
            ),
            onPressed: () async {
              await tafsirProvider.toggle();
              if (context.mounted) {
                _showToggleSnack(
                  context,
                  tafsirProvider.isEnabled
                      ? 'تم تفعيل ميزة التفسير'
                      : 'تم إلغاء ميزة التفسير',
                );
              }
            },
            tooltip: isTafsirEnabled ? 'إلغاء التفسير' : 'تفعيل التفسير',
          ),
          IconButton(
            icon: Icon(
              isListeningEnabled
                  ? Icons.volume_up
                  : Icons.volume_up_outlined,
              color: isListeningEnabled
                  ? const Color(0xFFFFC107)
                  : Colors.white70,
            ),
            tooltip: isListeningEnabled ? 'إيقاف التلاوة' : 'تفعيل التلاوة',
            onPressed: () async {
              if (isListeningEnabled) {
                audioProvider.disableListening();
                if (context.mounted) {
                  _showToggleSnack(context, 'تم إيقاف ميزة التلاوة');
                }
                return;
              }
              // التفعيل: يفحص الإنترنت أولاً
              final err = await audioProvider.enableListening();
              if (!context.mounted) return;
              if (err == 'no_internet') {
                ScaffoldMessenger.of(context).clearSnackBars();
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: const Text(
                      'تأكد من اتصالك بالإنترنت لتفعيل التلاوة',
                      textAlign: TextAlign.center,
                      style: TextStyle(fontWeight: FontWeight.bold),
                    ),
                    duration: const Duration(seconds: 3),
                    backgroundColor: Colors.red.shade700,
                  ),
                );
                return;
              }
              _showToggleSnack(
                context,
                '🎙️ اضغط رقم الآية ۝ لسماع التلاوة\nيتطلب اتصالاً بالإنترنت',
                duration: const Duration(seconds: 4),
              );
            },
          ),
          IconButton(
            icon: Icon(isBookmarked ? Icons.bookmark : Icons.bookmark_border),
            onPressed: () async {
              try {
                final pageData = provider.getPageSync(_currentPage);
                final surahName = pageData.verses.first.surahName;
                await bookmarksProvider.toggleBookmark(_currentPage, surahName);
                
                if (context.mounted) {
                  ScaffoldMessenger.of(context).clearSnackBars();
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(
                      content: Text(
                        isBookmarked 
                            ? 'تم إزالة الصفحة من الإشارات المرجعية' 
                            : 'تم حفظ الصفحة كعلامة مرجعية',
                        textAlign: TextAlign.center,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                      ),
                      duration: const Duration(seconds: 2),
                      backgroundColor: AppColors.primary,
                    ),
                  );
                }
              } catch (e) {
                debugPrint('Error toggling bookmark: $e');
              }
            },
            tooltip: 'حفظ الصفحة كعلامة مرجعية',
          ),
        ],
      ),
      body: SafeArea(
        child: provider.isLoading
            ? const Center(child: CircularProgressIndicator(color: _kGreenPrimary))
            : provider.error != null
                ? Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.error_outline, size: 64, color: AppColors.error),
                          const SizedBox(height: 16),
                          Text('خطأ: ${provider.error}'),
                          const SizedBox(height: 16),
                          ElevatedButton(
                            onPressed: () => provider.initialize(),
                            child: const Text('إعادة المحاولة'),
                          ),
                        ],
                      ),
                    ),
                  )
                : Stack(
                    children: [
                      Positioned.fill(
                        child: Directionality(
                          textDirection: TextDirection.rtl,
                          child: LayoutBuilder(
                            builder: (context, constraints) {
                              return ScrollablePositionedList.builder(
                                itemScrollController: _itemScrollController,
                                itemPositionsListener: _itemPositionsListener,
                                initialScrollIndex: widget.initialPage - 1,
                                itemCount: 604,
                                physics: const BouncingScrollPhysics(),
                                itemBuilder: (context, index) {
                                  final pageNumber = index + 1;
                                  final page = provider.getPageSync(pageNumber);
                                  return Padding(
                                    padding: EdgeInsets.only(
                                      bottom: Provider.of<AudioProvider>(context)
                                              .isAudioActive
                                          ? 96
                                          : 0,
                                    ),
                                    child: _MushafPageBody(
                                      page: page,
                                      pageNumber: pageNumber,
                                      maxWidth: constraints.maxWidth - 20,
                                      maxHeight: constraints.maxHeight,
                                      onJumpToAyah: _jumpToAyah,
                                    ),
                                  );
                                },
                              );
                            },
                          ),
                        ),
                      ),
                      Positioned(
                        bottom: 0,
                        left: 0,
                        right: 0,
                        child: const AudioMiniPlayer(),
                      ),
                    ],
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
  final void Function(int surah, int ayah)? onJumpToAyah;

  const _MushafPageBody({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
    this.onJumpToAyah,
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
        onJumpToAyah: widget.onJumpToAyah,
      ),
    );
  }
}

class _AdaptiveContent extends StatefulWidget {
  final QuranPage page;
  final int pageNumber;
  final double maxWidth;
  final double maxHeight;
  final void Function(int surah, int ayah)? onJumpToAyah;

  const _AdaptiveContent({
    required this.page,
    required this.pageNumber,
    required this.maxWidth,
    required this.maxHeight,
    this.onJumpToAyah,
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

      widgets.add(Padding(
        padding: const EdgeInsets.symmetric(horizontal: 5),
        child: _MutashabihatAwareVerseText(
          verses: verses,
          baseStyle: textStyle,
          fontSize: fs,
          skipFirstNWords: skipWords,
          onJumpToAyah: widget.onJumpToAyah,
        ),
      ));
    }

    widgets.add(const SizedBox(height: 30));
    widgets.add(_PageNumberFooter(pageNumber: widget.pageNumber));

    return widgets;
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

/// ويدجت يعرض آيات سورة واحدة كنص متصل، مع إمكانية:
/// - تلوين خلفية الآيات التي لها متشابهات (ألوان مختلفة)
/// - النقر على الآية المظلّلة لعرض المتشابهات
/// الأداء: البحث O(1)، والويدجت يُعاد بناؤه فقط عند تبديل الميزة.
class _MutashabihatAwareVerseText extends StatefulWidget {
  final List<QuranVerse> verses;
  final TextStyle baseStyle;
  final double fontSize;
  final int skipFirstNWords;
  final void Function(int surah, int ayah)? onJumpToAyah;

  const _MutashabihatAwareVerseText({
    required this.verses,
    required this.baseStyle,
    required this.fontSize,
    required this.skipFirstNWords,
    this.onJumpToAyah,
  });

  @override
  State<_MutashabihatAwareVerseText> createState() =>
      _MutashabihatAwareVerseTextState();
}

class _MutashabihatAwareVerseTextState
    extends State<_MutashabihatAwareVerseText> {
  /// مُتعرّفات النقر لكل آية (تُنشأ مرة واحدة في initState وتُدمّر في dispose)
  late final List<TapGestureRecognizer> _recognizers;
  /// مُتعرّفات تشغيل الصوت (على علامة نهاية الآية)
  late final List<TapGestureRecognizer> _playRecognizers;

  /// باليت ألوان خفيفة (شفافية 20%) للتمييز البصري على خلفية كريمية
  static const _palette = <Color>[
    Color(0x33FFD54F), // أصفر فاتح
    Color(0x3381C784), // أخضر فاتح
    Color(0x3381D4FA), // أزرق فاتح
    Color(0x33F48FB1), // وردي فاتح
    Color(0x33FFAB91), // برتقالي فاتح
    Color(0x33B39DDB), // بنفسجي فاتح
  ];

  /// ألوان حالة التشغيل
  static const _playingBg = Color(0x66FFC107); // ذهبي زاهي (تُتلى الآن)
  static const _playedBg = Color(0x1A8D6E63); // كهرماني خفيف (انتهت)

  @override
  void initState() {
    super.initState();
    _recognizers = [
      for (var i = 0; i < widget.verses.length; i++)
        TapGestureRecognizer()..onTap = () => _onVerseTap(i),
    ];
    _playRecognizers = [
      for (var i = 0; i < widget.verses.length; i++)
        TapGestureRecognizer()..onTap = () => _playVerse(i),
    ];
  }

  @override
  void dispose() {
    for (final r in _recognizers) {
      r.dispose();
    }
    for (final r in _playRecognizers) {
      r.dispose();
    }
    super.dispose();
  }

  /// تشغيل تلاوة آية محددة من قائمة آيات المجموعة الحالية.
  void _playVerse(int index) {
    final verse = widget.verses[index];
    final audio = context.read<AudioProvider>();
    // ابنِ قائمة التشغيل من آيات المجموعة (surah) الحالية
    final queue = widget.verses
        .map((v) => <String, dynamic>{
              'surah': v.surah,
              'ayah': v.ayah,
              'text': v.text,
              'name': v.surahName,
            })
        .toList();
    audio.playFromQueue(
      queue: queue,
      startSurah: verse.surah,
      startAyah: verse.ayah,
    );
  }

  void _onVerseTap(int index) {
    final verse = widget.verses[index];
    final mutashProvider = context.read<MutashabihatProvider>();
    final tafsirProvider = context.read<TafsirProvider>();

    // أولوية المتشابهات: إن كانت مُفعّلة والآية لها متشابهات → اعرضها
    if (mutashProvider.isEnabled &&
        mutashProvider.hasSimilar(verse.surah, verse.ayah)) {
      final similar = mutashProvider.findSimilar(verse.surah, verse.ayah);
      showMutashabihatBottomSheet(
        context: context,
        surah: verse.surah,
        ayah: verse.ayah,
        currentVerseText: verse.text,
        surahName: verse.surahName,
        similarVerses: similar,
        onVerseTap: (s, a) {
          Navigator.of(context).pop();
          widget.onJumpToAyah?.call(s, a);
        },
      );
      return;
    }

    // وإلا: التفسير إن كان مُفعّلاً
    if (tafsirProvider.isEnabled) {
      final block = tafsirProvider.findBlock(verse.surah, verse.ayah);
      if (block != null) {
        showTafsirBottomSheet(
          context: context,
          surah: verse.surah,
          ayah: verse.ayah,
          surahName: verse.surahName,
          verseText: verse.text,
          block: block,
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final mutashProvider = context.watch<MutashabihatProvider>();
    final tafsirProvider = context.watch<TafsirProvider>();
    final audio = context.watch<AudioProvider>();
    final spans = <InlineSpan>[];
    final verseEndStyle = widget.baseStyle.copyWith(
      color: _kGreenAccent,
      fontSize: widget.fontSize * 0.85,
    );
    int highlightIdx = 0;

    for (var i = 0; i < widget.verses.length; i++) {
      final verse = widget.verses[i];
      var text = verse.text;

      // تخطي البسملة إن لزم
      if (i == 0 && widget.skipFirstNWords > 0) {
        final words = text.trimLeft().split(' ');
        if (words.length > widget.skipFirstNWords) {
          text = words.skip(widget.skipFirstNWords).join(' ').trimLeft();
        }
      }

      final hasSimilar = mutashProvider.hasSimilar(verse.surah, verse.ayah);
      // حالة التشغيل لهذه الآية
      final playState = audio.stateFor(verse.surah, verse.ayah);

      // لون الخلفية بأولوية: تُتلى الآن > انتهت > متشابهات > لا شيء
      final Color? bg;
      if (playState == VersePlayState.playing) {
        bg = _playingBg;
      } else if (playState == VersePlayState.played) {
        bg = _playedBg;
      } else if (hasSimilar) {
        bg = _palette[highlightIdx++ % _palette.length];
      } else {
        bg = null;
      }

      // لون علامة الآية: ذهبي زاهي أثناء التشغيل، ذهبي خفيف عند تفعيل الاستماع
      // (إشارة بصرية بأنها قابلة للنقر)، أخضر عند عدم التفعيل
      final Color markerColor;
      if (playState == VersePlayState.playing) {
        markerColor = const Color(0xFFFFC107); // ذهبي زاهي
      } else if (audio.isListeningEnabled) {
        markerColor = const Color(0xFFD4A017); // ذهبي مكتَم (إشارة للتشغيل)
      } else {
        markerColor = _kGreenAccent; // أخضر عادي
      }

      // نربط نقر النص (تفسير/متشابهات) عند تفعيل أي ميزة
      final tapEnabled = mutashProvider.isEnabled || tafsirProvider.isEnabled;
      final recognizer = tapEnabled ? _recognizers[i] : null;
      // علامة الآية: قابلة للنقر للتشغيل فقط عند تفعيل الاستماع
      final playRecognizer = audio.isListeningEnabled ? _playRecognizers[i] : null;

      final match = _verseEndRegex.firstMatch(text);
      if (match != null) {
        if (match.start > 0) {
          spans.add(TextSpan(
            text: text.substring(0, match.start),
            style: widget.baseStyle.copyWith(backgroundColor: bg),
            recognizer: recognizer,
          ));
        }
        spans.add(TextSpan(
          text: ' ${match.group(0)} ',
          style: verseEndStyle.copyWith(color: markerColor, backgroundColor: bg),
          recognizer: playRecognizer,
        ));
      } else {
        spans.add(TextSpan(
          text: text,
          style: widget.baseStyle.copyWith(backgroundColor: bg),
          recognizer: recognizer,
        ));
      }

      // فاصل بين الآيات
      if (i < widget.verses.length - 1) {
        spans.add(const TextSpan(text: ' '));
      }
    }

    return RichText(
      text: TextSpan(children: spans),
      textAlign: TextAlign.justify,
      textDirection: TextDirection.rtl,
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
              fontSize: 20,
              fontWeight: FontWeight.bold,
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
            fontSize: 10,
            color: _kHeaderTextColor.withValues(alpha: 0.8),
          ),
        ),
        Text(
          value,
          style: const TextStyle(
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
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: _kGreenPrimary,
          ),
        ),
      ),
    );
  }
}

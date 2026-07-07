import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/tafsir.dart';
import '../../domain/models/tafsir_segment.dart';

/// نافذة منبثقة تعرض تفسير السعدي لآية محددة.
///
/// عنونة ذكية:
///   - كتل ذات علامات `{N}`: تُفصَل إلى مقاطع، كل مقطع يسبقه شارة `۝N`،
///     مع خط فاصل بين المقاطع، وتمييز ذهبي للمقطع الذي ضُغطت عليه آيته.
///   - كتل بنطاقات `{N ـ M}`: شارة موحدة تعرض النطاق.
///   - المقدمة (مكية/مدنية) تُعرض كنص رمادي صغير أعلى التفسير.
class TafsirBottomSheet extends StatelessWidget {
  final int surah;
  final int ayah;
  final String surahName;
  final String verseText;
  final TafsirBlock block;

  const TafsirBottomSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.surahName,
    required this.verseText,
    required this.block,
  });

  @override
  Widget build(BuildContext context) {
    final segments = parseTafsirBlock(block.text);
    final hasSections =
        segments.any((s) => s.type == TafsirSegType.ayah || s.type == TafsirSegType.range);
    final coversMultiple = block.ayahKeys.length > 1;

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.85,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFCF9F1),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(),
          _buildHeader(coversMultiple),
          Flexible(
            child: ListView(
              padding: const EdgeInsets.symmetric(horizontal: 20),
              children: [
                _buildVerseCard(),
                const SizedBox(height: 16),
                if (hasSections)
                  ..._buildSeparatedSections(segments)
                else
                  _buildPlainText(block.text),
                const SizedBox(height: 24),
              ],
            ),
          ),
          _buildCloseButton(context),
        ],
      ),
    );
  }

  Widget _buildHandle() => Center(
        child: Container(
          margin: const EdgeInsets.only(top: 12, bottom: 8),
          width: 40,
          height: 4,
          decoration: BoxDecoration(
            color: Colors.grey[400],
            borderRadius: BorderRadius.circular(2),
          ),
        ),
      );

  Widget _buildHeader(bool coversMultiple) => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.menu_book,
                  color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const Text('تفسير السعدي',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  Text(
                      coversMultiple
                          ? 'يغطي ${block.ayahKeys.length} آيات'
                          : 'سورة $surahName - آية $ayah',
                      style: const TextStyle(
                          fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
          ],
        ),
      );

  Widget _buildVerseCard() => Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.primary.withValues(alpha: 0.08),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(
              color: AppColors.primary.withValues(alpha: 0.3), width: 2),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Icon(Icons.format_quote,
                  color: AppColors.primary, size: 18),
              const SizedBox(width: 6),
              Text('سورة $surahName - آية $ayah',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
            ]),
            const SizedBox(height: 10),
            Text(verseText,
                style: const TextStyle(
                    fontFamily: 'Uthmani',
                    fontSize: 18,
                    height: 1.6,
                    color: Color(0xFF155E27),
                    fontWeight: FontWeight.bold),
                textDirection: TextDirection.rtl),
          ],
        ),
      );

  // ── الفصل بمقاطع مع شارات ──
  List<Widget> _buildSeparatedSections(List<TafsirSegment> segments) {
    final widgets = <Widget>[];
    for (final seg in segments) {
      switch (seg.type) {
        case TafsirSegType.preamble:
          widgets.add(_Preamble(text: seg.text));
          widgets.add(const SizedBox(height: 12));
          break;
        case TafsirSegType.ayah:
          final isPressed = seg.ayahNumber == ayah;
          widgets.add(_AyahSection(
            label: '${seg.ayahNumber}',
            text: seg.text,
            isPressed: isPressed,
            isRange: false,
          ));
          widgets.add(const SizedBox(height: 8));
          widgets.add(const _SectionDivider());
          widgets.add(const SizedBox(height: 8));
          break;
        case TafsirSegType.range:
          widgets.add(_AyahSection(
            label: seg.rangeLabel ?? '',
            text: seg.text,
            isPressed: false,
            isRange: true,
          ));
          widgets.add(const SizedBox(height: 8));
          widgets.add(const _SectionDivider());
          widgets.add(const SizedBox(height: 8));
          break;
        case TafsirSegType.plain:
          widgets.add(_buildPlainText(seg.text));
          break;
      }
    }
    // أزل آخر فاصل زائد
    if (widgets.length >= 2) {
      widgets.removeLast(); // SizedBox
      widgets.removeLast(); // Divider
      widgets.removeLast(); // SizedBox
    }
    return widgets;
  }

  Widget _buildPlainText(String text) => SelectableText(
        text,
        style: const TextStyle(
          fontSize: 16,
          height: 1.9,
          color: Color(0xFF1B261D),
        ),
        textDirection: TextDirection.rtl,
        textAlign: TextAlign.justify,
      );

  Widget _buildCloseButton(BuildContext context) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: () => Navigator.pop(context),
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12)),
                elevation: 0,
              ),
              child: const Text('إغلاق',
                  style:
                      TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          ),
        ),
      );
}

/// مقدمة الكتلة (مكية/مدنية...) — نص رمادي صغير مائل
class _Preamble extends StatelessWidget {
  final String text;
  const _Preamble({required this.text});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.grey.withValues(alpha: 0.08),
        borderRadius: BorderRadius.circular(8),
      ),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 12,
          color: Colors.grey[700],
          fontStyle: FontStyle.italic,
        ),
        textDirection: TextDirection.rtl,
      ),
    );
  }
}

/// مقطع تفسير آية واحدة أو نطاق — شارة + نص + خلفية مميّزة عند الضغط
class _AyahSection extends StatelessWidget {
  final String label;
  final String text;
  final bool isPressed;
  final bool isRange;
  const _AyahSection({
    required this.label,
    required this.text,
    required this.isPressed,
    required this.isRange,
  });

  @override
  Widget build(BuildContext context) {
    final badgeColor = isPressed
        ? const Color(0xFFFFC107) // ذهبي للآية المضغوطة
        : isRange
            ? const Color(0xFF8D6E63) // بني للنطاق
            : AppColors.primary; // أخضر للآية العادية

    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(12),
      decoration: isPressed
          ? BoxDecoration(
              color: const Color(0xFFFFC107).withValues(alpha: 0.10),
              borderRadius: BorderRadius.circular(10),
              border: Border.all(
                  color: const Color(0xFFFFC107).withValues(alpha: 0.5),
                  width: 1.5),
            )
          : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // شارة رقم الآية / النطاق
          Row(
            children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                decoration: BoxDecoration(
                  color: badgeColor,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      isRange ? 'الآيات' : 'آية',
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 10,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(width: 4),
                    Text(
                      label,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 13,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ],
                ),
              ),
              if (isPressed) ...[
                const SizedBox(width: 8),
                const Icon(Icons.my_location,
                    size: 14, color: Color(0xFFFFC107)),
              ],
            ],
          ),
          const SizedBox(height: 10),
          SelectableText(
            text,
            style: const TextStyle(
              fontSize: 15,
              height: 1.9,
              color: Color(0xFF1B261D),
            ),
            textDirection: TextDirection.rtl,
            textAlign: TextAlign.justify,
          ),
        ],
      ),
    );
  }
}

class _SectionDivider extends StatelessWidget {
  const _SectionDivider();
  @override
  Widget build(BuildContext context) => Divider(
        height: 1,
        color: Colors.grey.withValues(alpha: 0.25),
      );
}

/// دالة مساعدة لعرض النافذة
void showTafsirBottomSheet({
  required BuildContext context,
  required int surah,
  required int ayah,
  required String surahName,
  required String verseText,
  required TafsirBlock block,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.75,
      minChildSize: 0.4,
      maxChildSize: 0.95,
      builder: (context, _) => TafsirBottomSheet(
        surah: surah,
        ayah: ayah,
        surahName: surahName,
        verseText: verseText,
        block: block,
      ),
    ),
  );
}

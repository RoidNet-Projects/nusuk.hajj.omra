import 'package:flutter/material.dart';
import '../utils/surah_title.dart';

/// ترويسة السورة كما في حفص، بألوان نسك الخضراء والكريمية:
/// إطار ذهبي، والاسم وحده في المنتصف بلا كلمة «سورة»،
/// وشارتا «رقمها» و«آياتها» بعرض ثابت وأرقام لاتينية.
class MushafSurahHeader extends StatelessWidget {
  final String name;
  final int? verseCount;
  final int surahNumber;
  final double fontSize;

  const MushafSurahHeader({
    super.key,
    required this.name,
    required this.verseCount,
    required this.surahNumber,
    required this.fontSize,
  });

  static const Color _greenPrimary = Color(0xFF155E27);
  static const Color _gold = Color(0xFFC9A227);
  static const Color _headerText = Color(0xFFFFFFFF);

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.only(bottom: 20, top: 10),
      padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
      decoration: BoxDecoration(
        color: _greenPrimary,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: _gold, width: 1.5),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.1),
            blurRadius: 8,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Row(
        children: [
          _InfoBadge(label: 'رقمها', value: '$surahNumber'),
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              // الاسم يتقلّص ولا يُقصّ: عرض 360 مع اسم طويل لا يفي.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                child: Text(
                  surahTitle(name),
                  // في المنتصف كما في ترويسة المصحف المطبوع.
                  textAlign: TextAlign.center,
                  style: const TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                    color: _headerText,
                  ),
                ),
              ),
            ),
          ),
          if (verseCount != null)
            _InfoBadge(label: 'آياتها', value: '$verseCount')
          else
            const SizedBox(width: 56),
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
    // عرض ثابت متماثل للشارتين: المنتصف بينهما هو منتصف الصفحة فعلًا،
    // فيقع الاسم في منتصف الترويسة لا منزاحًا ناحية الشارة الأوسع.
    // القيمة أرقام لاتينية (0-9) دائمًا.
    return SizedBox(
      width: 56,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            label,
            style: TextStyle(
              fontSize: 10,
              color: MushafSurahHeader._headerText.withValues(alpha: 0.8),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.bold,
              color: MushafSurahHeader._headerText,
            ),
          ),
        ],
      ),
    );
  }
}

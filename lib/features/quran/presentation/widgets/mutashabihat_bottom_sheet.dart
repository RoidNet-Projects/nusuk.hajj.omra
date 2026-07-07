import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/mutashabihat.dart';

/// نافذة منبثقة تعرض الآيات المتشابهة لآية محددة.
class MutashabihatBottomSheet extends StatelessWidget {
  final int surah;
  final int ayah;
  final String currentVerseText;
  final List<SimilarAyah> similarVerses;
  final String surahName;
  final void Function(int surah, int ayah)? onVerseTap;

  const MutashabihatBottomSheet({
    super.key,
    required this.surah,
    required this.ayah,
    required this.currentVerseText,
    required this.similarVerses,
    required this.surahName,
    this.onVerseTap,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.8,
      ),
      decoration: const BoxDecoration(
        color: Color(0xFFFCF9F1),
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          _buildHandle(),
          _buildHeader(),
          _buildCurrentVerse(),
          Flexible(
            child: ListView.builder(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: similarVerses.length,
              itemBuilder: (context, index) =>
                  _SimilarVerseItem(
                    verse: similarVerses[index],
                    onJump: onVerseTap != null
                        ? () => onVerseTap!(similarVerses[index].surah,
                            similarVerses[index].ayah)
                        : null,
                  ),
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

  Widget _buildHeader() => Padding(
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(10),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                shape: BoxShape.circle,
              ),
              child: const Icon(Icons.auto_awesome,
                  color: AppColors.primary, size: 24),
            ),
            const SizedBox(width: 12),
            const Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('الآيات المتشابهة',
                      style: TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          color: AppColors.primary)),
                  Text('اضغط أي آية للانتقال إليها',
                      style: TextStyle(fontSize: 12, color: Colors.grey)),
                ],
              ),
            ),
            Container(
              padding:
                  const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
              decoration: BoxDecoration(
                color: AppColors.primary.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(20),
              ),
              child: Text('${similarVerses.length} آية',
                  style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
            ),
          ],
        ),
      );

  Widget _buildCurrentVerse() => Container(
        margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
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
              const Icon(Icons.location_on,
                  color: AppColors.primary, size: 16),
              const SizedBox(width: 6),
              Text('سورة $surahName - آية $ayah',
                  style: const TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.bold,
                      color: AppColors.primary)),
              const Spacer(),
              const Text('الآية الحالية',
                  style: TextStyle(fontSize: 11, color: Colors.grey)),
            ]),
            const SizedBox(height: 10),
            Text(currentVerseText,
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

class _SimilarVerseItem extends StatelessWidget {
  final SimilarAyah verse;
  final VoidCallback? onJump;

  const _SimilarVerseItem({required this.verse, this.onJump});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onJump,
          borderRadius: BorderRadius.circular(12),
          child: Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(color: Colors.grey[300]!, width: 1),
            ),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(children: [
                  Container(
                    padding: const EdgeInsets.symmetric(
                        horizontal: 8, vertical: 4),
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(8),
                    ),
                    child: Text('سورة ${verse.name} - آية ${verse.ayah}',
                        style: const TextStyle(
                            fontSize: 12,
                            fontWeight: FontWeight.bold,
                            color: AppColors.primary)),
                  ),
                  const Spacer(),
                  if (onJump != null)
                    Row(mainAxisSize: MainAxisSize.min, children: [
                      const Text('انتقال',
                          style: TextStyle(
                              fontSize: 11,
                              color: AppColors.primary,
                              fontWeight: FontWeight.bold)),
                      const Icon(Icons.arrow_back_ios_new,
                          size: 14, color: AppColors.primary),
                    ]),
                ]),
                const SizedBox(height: 12),
                Text(verse.text,
                    style: const TextStyle(
                        fontFamily: 'Uthmani',
                        fontSize: 18,
                        height: 1.6,
                        color: Color(0xFF1B261D)),
                    textDirection: TextDirection.rtl),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// دالة مساعدة لعرض النافذة
void showMutashabihatBottomSheet({
  required BuildContext context,
  required int surah,
  required int ayah,
  required String currentVerseText,
  required String surahName,
  required List<SimilarAyah> similarVerses,
  void Function(int surah, int ayah)? onVerseTap,
}) {
  showModalBottomSheet(
    context: context,
    isScrollControlled: true,
    backgroundColor: Colors.transparent,
    builder: (context) => DraggableScrollableSheet(
      initialChildSize: 0.7,
      minChildSize: 0.4,
      maxChildSize: 0.9,
      builder: (context, _) => MutashabihatBottomSheet(
        surah: surah,
        ayah: ayah,
        currentVerseText: currentVerseText,
        surahName: surahName,
        similarVerses: similarVerses,
        onVerseTap: onVerseTap,
      ),
    ),
  );
}
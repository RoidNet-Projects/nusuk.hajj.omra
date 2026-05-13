import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/constants/app_assets.dart';
import '../providers/quran_provider.dart';

class SurahDetailPage extends ConsumerWidget {
  final int surahNumber;

  const SurahDetailPage({super.key, required this.surahNumber});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final surahAsync = ref.watch(surahDetailProvider(surahNumber));

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: surahAsync.when(
          data: (surah) => Text(surah.name),
          loading: () => const Text('جاري التحميل...'),
          error: (e, s) => const Text('خطأ'),
        ),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: Stack(
        children: [
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),
          surahAsync.when(
            data: (surah) => Column(
              children: [
                _buildSurahHeader(surah),
                Expanded(
                  child: ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: surah.verses.length,
                    itemBuilder: (context, index) {
                      final ayah = surah.verses[index];
                      return _buildAyahTile(context, ayah, index == 0 && surah.id != 1 && surah.id != 9);
                    },
                  ),
                ),
              ],
            ),
            loading: () => const Center(child: CircularProgressIndicator()),
            error: (err, stack) => Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text('حدث خطأ: $err'),
                  ElevatedButton(
                    onPressed: () => ref.refresh(surahDetailProvider(surahNumber)),
                    child: const Text('إعادة المحاولة'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSurahHeader(dynamic surah) {
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(24),
      margin: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: AppColors.greenGradient,
        borderRadius: BorderRadius.circular(25),
        boxShadow: [
          BoxShadow(
            color: AppColors.primary.withValues(alpha: 0.3),
            blurRadius: 10,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        children: [
          Text(
            surah.name,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 28,
              fontWeight: FontWeight.bold,
              fontFamily: 'Uthmani',
            ),
          ),
          const SizedBox(height: 8),
          Text(
            surah.translation,
            style: const TextStyle(
              color: Colors.white70,
              fontSize: 16,
            ),
          ),
          const Divider(color: Colors.white24, height: 32),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _headerInfoItem(surah.type == 'meccan' ? 'مكية' : 'مدنية', Icons.location_on),
              const SizedBox(width: 24),
              _headerInfoItem('${surah.totalVerses} آية', Icons.format_list_numbered),
            ],
          ),
          if (surah.id != 1 && surah.id != 9) ...[
            const SizedBox(height: 24),
            const Text(
              'بِسْمِ اللَّهِ الرَّحْمَٰنِ الرَّحِيمِ',
              style: TextStyle(
                color: Colors.white,
                fontSize: 28,
                fontFamily: 'Uthmani',
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _headerInfoItem(String label, IconData icon) {
    return Row(
      children: [
        Icon(icon, color: AppColors.secondary, size: 16),
        const SizedBox(width: 8),
        Text(
          label,
          style: const TextStyle(color: Colors.white, fontSize: 14),
        ),
      ],
    );
  }

  Widget _buildAyahTile(BuildContext context, dynamic ayah, bool showBismillah) {
    return Container(
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: const BoxDecoration(
        border: Border(bottom: BorderSide(color: Colors.black12, width: 0.5)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Container(
                width: 32,
                height: 32,
                decoration: const BoxDecoration(
                  color: AppColors.primary,
                  shape: BoxShape.circle,
                ),
                child: Center(
                  child: Text(
                    '${ayah.id}',
                    style: const TextStyle(color: Colors.white, fontSize: 12, fontWeight: FontWeight.bold),
                  ),
                ),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Text(
                  ayah.text,
                  textAlign: TextAlign.right,
                  style: const TextStyle(
                    fontSize: 26,
                    height: 2.2,
                    fontFamily: 'Uthmani',
                    color: AppColors.textPrimary,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            ayah.translation,
            style: AppTypography.labelSmall.copyWith(color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }
}

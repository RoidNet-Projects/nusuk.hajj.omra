import 'package:flutter/material.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/repositories/audio_repository.dart';
import '../providers/audio_provider.dart';
import 'package:provider/provider.dart';

/// نافذة اختيار القارئ. تعرض كل القرّاء المتوفّرين (26 قارئاً)
/// مع تمييز القارئ الحالي، وتسمح بالتبديل الفوري.
class ReciterPickerDialog extends StatelessWidget {
  const ReciterPickerDialog({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioProvider>();
    final reciters = AudioRepository.reciters;

    return Dialog(
      backgroundColor: const Color(0xFFFCF9F1),
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 40),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // الرأس
          Container(
            padding: const EdgeInsets.fromLTRB(20, 18, 12, 14),
            decoration: const BoxDecoration(
              color: AppColors.primary,
              borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
            ),
            child: Row(
              children: [
                const Icon(Icons.record_voice_over,
                    color: Colors.white, size: 24),
                const SizedBox(width: 10),
                const Expanded(
                  child: Text(
                    'اختيار القارئ',
                    style: TextStyle(
                      color: Colors.white,
                      fontSize: 18,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
                IconButton(
                  icon: const Icon(Icons.close, color: Colors.white70),
                  onPressed: () => Navigator.pop(context),
                ),
              ],
            ),
          ),
          // القائمة
          Flexible(
            child: ListView.separated(
              shrinkWrap: true,
              padding: const EdgeInsets.symmetric(vertical: 8),
              itemCount: reciters.length,
              separatorBuilder: (_, __) => Divider(
                height: 1,
                color: Colors.grey.withValues(alpha: 0.15),
                indent: 16,
                endIndent: 16,
              ),
              itemBuilder: (context, i) {
                final r = reciters[i];
                final isSelected = r.id == audio.reciterId;
                return ListTile(
                  leading: CircleAvatar(
                    backgroundColor: isSelected
                        ? const Color(0xFFFFC107)
                        : AppColors.primary.withValues(alpha: 0.12),
                    child: Icon(
                      isSelected ? Icons.check : Icons.person,
                      color: isSelected
                          ? Colors.white
                          : AppColors.primary,
                      size: 20,
                    ),
                  ),
                  title: Text(
                    r.name,
                    style: TextStyle(
                      fontSize: 15,
                      fontWeight:
                          isSelected ? FontWeight.bold : FontWeight.normal,
                      color: isSelected
                          ? const Color(0xFFB8860B)
                          : const Color(0xFF1B261D),
                    ),
                  ),
                  trailing: Text(
                    '${r.bitrate}',
                    style: TextStyle(
                      fontSize: 11,
                      color: Colors.grey[500],
                    ),
                  ),
                  selected: isSelected,
                  selectedTileColor: const Color(0xFFFFC107).withValues(alpha: 0.08),
                  onTap: () {
                    audio.setReciter(r.id);
                    Navigator.pop(context);
                  },
                );
              },
            ),
          ),
          // تذييل
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 14),
            child: Text(
              '${reciters.length} قارئاً متوفّراً • التلاوات تبث مباشرة عبر الإنترنت',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: 11,
                color: Colors.grey[600],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// دالة مساعدة لعرض منتقي القرّاء
void showReciterPickerDialog(BuildContext context) {
  showDialog(
    context: context,
    builder: (_) => const ReciterPickerDialog(),
  );
}

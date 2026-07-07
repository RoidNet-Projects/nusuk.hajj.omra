import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../../../../core/theme/app_colors.dart';
import '../providers/audio_provider.dart';
import 'reciter_picker_dialog.dart';

/// اسم وضع التشغيل بالعربية (يُستخدم في العنوان الفرعي للمشغّل)
String _modeWord(AudioProvider a) {
  switch (a.mode) {
    case PlayMode.sequential:
      return 'تشغيل متسلسل';
    case PlayMode.single:
      return 'آية واحدة';
    case PlayMode.repeat:
      final c = a.repeatCount;
      // أثناء التكرار أظهر التقدّم: «تكرار ٢/٣»
      if (c == null) return 'تكرار ∞';
      return 'تكرار (${a.repeatIteration + 1}/$c)';
  }
}

/// شريط المشغّل العائم أسفل المصحف.
/// يظهر فقط عند وجود تلاوة نشطة، ويوفّر: تشغيل/إيقاف، السابق/التالي،
/// شريط تقدم، تبديل وضع التشغيل (متسلسل/تكرار/مفرد)، وإيقاف.
class AudioMiniPlayer extends StatelessWidget {
  const AudioMiniPlayer({super.key});

  @override
  Widget build(BuildContext context) {
    final audio = context.watch<AudioProvider>();

    // معالجة خطأ الإنترنت
    if (audio.error == 'no_internet') {
      return _NetworkErrorBar(
        message: 'تشغيل التلاوات يتطلب اتصالاً بالإنترنت',
        onClose: () => audio.stop(),
      );
    }

    if (!audio.isAudioActive) return const SizedBox.shrink();

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      decoration: BoxDecoration(
        color: const Color(0xFF155E27),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.25),
            blurRadius: 12,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 10, 8, 10),
            child: Row(
              children: [
                // مؤشر بث مباشر (نقطة حمراء نابضة)
                _LiveDot(isPlaying: audio.isPlaying),
                const SizedBox(width: 8),
                // معلومات الآية + القارئ (قابل للنقر لتبديل القارئ)
                Expanded(
                  child: GestureDetector(
                    onTap: () => showReciterPickerDialog(context),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Text(
                          'سورة ${audio.currentName} - آية ${audio.currentAyah}',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 13,
                            fontWeight: FontWeight.bold,
                          ),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                        const SizedBox(height: 2),
                        Row(
                          children: [
                            Icon(
                              audio.isLoading
                                  ? Icons.hourglass_top
                                  : Icons.record_voice_over,
                              size: 11,
                              color: const Color(0xFFFFC107),
                            ),
                            const SizedBox(width: 4),
                            Expanded(
                              child: Text(
                                audio.isLoading
                                    ? 'جارٍ التحميل…'
                                    : '${_modeWord(audio)} • ${audio.reciterName}',
                                style: const TextStyle(
                                  color: Color(0xFFFFC107),
                                  fontSize: 11,
                                ),
                                maxLines: 1,
                                overflow: TextOverflow.ellipsis,
                              ),
                            ),
                            const Icon(Icons.unfold_more,
                              size: 12, color: Colors.white54),
                          ],
                        ),
                      ],
                    ),
                  ),
                ),
                // أزرار التحكم
                _Controls(audio: audio),
              ],
            ),
          ),
          // شريط التقدم — يستمع للقيمة فقط (لا يعيد بناء المصحف)
          Padding(
            padding: const EdgeInsets.only(left: 16, right: 16, bottom: 8),
            child: _ProgressBar(audio: audio),
          ),
        ],
      ),
    );
  }
}

class _LiveDot extends StatelessWidget {
  final bool isPlaying;
  const _LiveDot({required this.isPlaying});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: 8,
      height: 8,
      decoration: BoxDecoration(
        color: isPlaying ? const Color(0xFFFF5252) : Colors.white38,
        shape: BoxShape.circle,
      ),
    );
  }
}

class _Controls extends StatelessWidget {
  final AudioProvider audio;
  const _Controls({required this.audio});

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        // وضع التشغيل — شارة ذكية تعرض الحالة بوضوح
        _ModeBadge(audio: audio),
        IconButton(
          icon: const Icon(Icons.skip_previous, size: 22),
          color: Colors.white,
          onPressed: audio.isFirst ? null : audio.previous,
          visualDensity: VisualDensity.compact,
        ),
        // زر التشغيل/الإيقاف المركزي
        audio.isLoading
            ? const Padding(
                padding: EdgeInsets.all(8),
                child: SizedBox(
                  width: 22,
                  height: 22,
                  child: CircularProgressIndicator(
                    color: Colors.white,
                    strokeWidth: 2,
                  ),
                ),
              )
            : IconButton(
                icon: Icon(
                  audio.isPlaying ? Icons.pause_circle_filled : Icons.play_circle_filled,
                  size: 38,
                ),
                color: Colors.white,
                onPressed: audio.togglePlayPause,
              ),
        IconButton(
          icon: const Icon(Icons.skip_next, size: 22),
          color: Colors.white,
          onPressed: audio.isLast ? null : audio.next,
          visualDensity: VisualDensity.compact,
        ),
        IconButton(
          icon: const Icon(Icons.close, size: 18),
          color: Colors.white70,
          tooltip: 'إيقاف',
          onPressed: audio.stop,
          visualDensity: VisualDensity.compact,
        ),
      ],
    );
  }
}

/// شارة وضع التشغيل: تعرض رمز الوضع بوضوح (≡, ×2, ×3, ×6, ∞, 1)
/// وتتبدّل مع كل نقرة.
class _ModeBadge extends StatelessWidget {
  final AudioProvider audio;
  const _ModeBadge({required this.audio});

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: _modeLabel(audio),
      child: InkWell(
        onTap: audio.cycleMode,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 6),
          decoration: BoxDecoration(
            color: const Color(0xFFFFC107).withValues(alpha: 0.18),
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFFFC107), width: 1),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(_modeIcon(audio), size: 14, color: const Color(0xFFFFC107)),
              const SizedBox(width: 4),
              Text(
                _modeSymbol(audio),
                style: const TextStyle(
                  color: Color(0xFFFFC107),
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _modeIcon(AudioProvider a) {
    switch (a.mode) {
      case PlayMode.sequential:
        return Icons.playlist_play;
      case PlayMode.repeat:
        return Icons.repeat;
      case PlayMode.single:
        return Icons.stop_circle_outlined;
    }
  }

  /// رمز نصّي قصير للشارة
  String _modeSymbol(AudioProvider a) {
    switch (a.mode) {
      case PlayMode.sequential:
        return 'متسلسل';
      case PlayMode.single:
        return 'مرة واحدة';
      case PlayMode.repeat:
        return a.repeatCount == null ? '∞' : '×${a.repeatCount}';
    }
  }

  String _modeLabel(AudioProvider a) {
    switch (a.mode) {
      case PlayMode.sequential:
        return 'تشغيل متسلسل';
      case PlayMode.single:
        return 'آية واحدة';
      case PlayMode.repeat:
        return a.repeatCount == null ? 'تكرار لا نهائي' : 'تكرار ${a.repeatCount}×';
    }
  }
}

class _ProgressBar extends StatelessWidget {
  final AudioProvider audio;
  const _ProgressBar({required this.audio});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTapDown: (details) {
        final box = context.findRenderObject() as RenderBox;
        final frac = (details.localPosition.dx / box.size.width).clamp(0.0, 1.0);
        audio.seek(frac);
      },
      child: ValueListenableBuilder<double>(
        valueListenable: audio.progressNotifier,
        builder: (context, value, _) => ClipRRect(
          borderRadius: BorderRadius.circular(3),
          child: LinearProgressIndicator(
            value: value,
            minHeight: 4,
            backgroundColor: Colors.white24,
            valueColor:
                const AlwaysStoppedAnimation<Color>(Color(0xFFFFC107)),
          ),
        ),
      ),
    );
  }
}

class _NetworkErrorBar extends StatelessWidget {
  final String message;
  final VoidCallback onClose;
  const _NetworkErrorBar({required this.message, required this.onClose});

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: AppColors.secondary.withValues(alpha: 0.95),
        borderRadius: BorderRadius.circular(16),
      ),
      child: Row(
        children: [
          const Icon(Icons.wifi_off, color: Colors.white, size: 22),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              message,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 13,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          IconButton(
            icon: const Icon(Icons.close, color: Colors.white70),
            onPressed: onClose,
          ),
        ],
      ),
    );
  }
}
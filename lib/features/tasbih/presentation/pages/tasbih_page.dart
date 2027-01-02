import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';
import 'package:audioplayers/audioplayers.dart';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/services/ad_service.dart';
import '../providers/tasbih_provider.dart';

class TasbihPage extends ConsumerStatefulWidget {
  const TasbihPage({super.key});

  @override
  ConsumerState<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends ConsumerState<TasbihPage> {
  late final AudioPlayer _audioPlayer;

  @override
  void initState() {
    super.initState();
    _audioPlayer = AudioPlayer();
  }

  @override
  void dispose() {
    _audioPlayer.dispose();
    super.dispose();
  }
  @override
  Widget build(BuildContext context) {
    final tasbihState = ref.watch(tasbihProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('المسبحة الإلكترونية'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: Icon(
              tasbihState.isSoundEnabled ? Icons.volume_up : Icons.volume_off,
              color: AppColors.primary,
            ),
            onPressed: () => ref.read(tasbihProvider.notifier).toggleSound(),
            tooltip: 'صوت التنبيه',
          ),
          IconButton(
            icon: Icon(
              tasbihState.isVibrationEnabled ? Icons.vibration : Icons.phonelink_erase,
              color: AppColors.primary,
            ),
            onPressed: () => ref.read(tasbihProvider.notifier).toggleVibration(),
            tooltip: 'الاهتزاز',
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _handleIncrement(ref, tasbihState),
        child: Stack(
          children: [
            Positioned.fill(
              child: Image.asset(
                AppAssets.islamicBg,
                fit: BoxFit.cover,
                opacity: const AlwaysStoppedAnimation(0.08),
              ),
            ),
            
            SafeArea(
              child: Column(
                children: [
                  const SizedBox(height: 10),
                  _buildDailyProgress(tasbihState),
                  const SizedBox(height: 20),
                  
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                    margin: const EdgeInsets.symmetric(horizontal: 20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(20),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.1),
                          blurRadius: 10,
                          offset: const Offset(0, 4),
                        ),
                      ],
                      border: Border.all(color: AppColors.primary.withValues(alpha: 0.2)),
                    ),
                    child: Column(
                      children: [
                        const Text(
                          'الذكر الحالي',
                          style: TextStyle(
                            fontSize: 12,
                            color: AppColors.textSecondary,
                            fontFamily: AppTypography.fontFamily,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          tasbihState.currentTasbih,
                          textAlign: TextAlign.center,
                          style: AppTypography.h2.copyWith(color: AppColors.primary),
                        ),
                      ],
                    ),
                  ).animate().fadeIn(duration: 600.ms).slideY(begin: -0.2, end: 0),

                  const Spacer(),

                  // Counter UI (Visual Only, tap is handled by parent GestureDetector)
                  Center(
                    child: _buildCounter(tasbihState.count),
                  ),

                  const Spacer(),

                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
                    child: Row(
                      children: [
                        Expanded(
                          flex: 2,
                          child: ElevatedButton.icon(
                            onPressed: () => _showTasbihLibrary(context, ref),
                            icon: const Icon(Icons.library_books),
                            label: const Text('مكتبة الأذكار'),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.surface,
                              foregroundColor: AppColors.primary,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                                side: const BorderSide(color: AppColors.primary),
                              ),
                            ),
                          ),
                        ),
                        const SizedBox(width: 16),
                        Expanded(
                          child: ElevatedButton(
                            onPressed: () {
                              final completedSet = tasbihState.count >= 100;
                              ref.read(tasbihProvider.notifier).reset();
                              if (tasbihState.isVibrationEnabled) {
                                HapticFeedback.heavyImpact();
                              }
                              // Only after the user explicitly ends a
                              // completed 100-count set; never while
                              // tapping/counting.
                              if (completedSet) {
                                AdService.showInterstitial(
                                    reason: 'tasbih_set_complete');
                              }
                            },
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.error.withValues(alpha: 0.1),
                              foregroundColor: AppColors.error,
                              padding: const EdgeInsets.symmetric(vertical: 16),
                              elevation: 0,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(15),
                              ),
                            ),
                            child: const Icon(Icons.refresh),
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDailyProgress(TasbihState state) {
    double progress = state.dailyTotal / state.dailyGoal;
    if (progress > 1.0) progress = 1.0;

    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: InkWell(
        onTap: _showGoalDialog,
        borderRadius: BorderRadius.circular(15),
        child: Container(
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.primary.withValues(alpha: 0.05),
            borderRadius: BorderRadius.circular(15),
          ),
          child: Column(
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  Text(
                    'الهدف اليومي: ${state.dailyGoal}',
                    style: const TextStyle(fontSize: 12, color: AppColors.textSecondary),
                  ),
                  Text(
                    'المجموع اليومي: ${state.dailyTotal}',
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.bold, color: AppColors.primary),
                  ),
                ],
              ),
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(10),
                child: LinearProgressIndicator(
                  value: progress,
                  minHeight: 10,
                  backgroundColor: Colors.grey[200],
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCounter(int count) {
    bool isMilestone = count > 0 && (count % 33 == 0 || count % 100 == 0);
    
    return Container(
      width: 250,
      height: 250,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: Colors.white,
        border: Border.all(
          color: isMilestone ? AppColors.secondary : AppColors.primary,
          width: 8,
        ),
        boxShadow: [
          BoxShadow(
            color: (isMilestone ? AppColors.secondary : AppColors.primary).withValues(alpha: 0.2),
            blurRadius: isMilestone ? 35 : 20,
            spreadRadius: isMilestone ? 6 : 2,
          ),
        ],
      ),
      child: Stack(
        alignment: Alignment.center,
        children: [
          // Background Image (The Misbaha)
          Opacity(
            opacity: 0.1,
            child: Image.asset(
              AppAssets.sabah,
              width: 160,
              height: 160,
              fit: BoxFit.contain,
            ),
          ),

          if (isMilestone)
            const Positioned.fill(
              child: Padding(
                padding: EdgeInsets.all(4),
                child: CircularProgressIndicator(
                  value: 1.0,
                  strokeWidth: 4,
                  color: AppColors.secondary,
                ),
              ),
            ).animate(onPlay: (controller) => controller.repeat()).rotate(duration: 3.seconds),
             
          Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                '$count',
                style: TextStyle(
                  fontSize: 70,
                  fontWeight: FontWeight.bold,
                  color: isMilestone ? AppColors.secondary : AppColors.primary,
                  fontFamily: AppTypography.fontFamily,
                ),
              ),
              if (isMilestone)
                Text(
                  'ما شاء الله',
                  style: TextStyle(
                    fontSize: 14,
                    color: AppColors.secondary,
                    fontWeight: FontWeight.bold,
                    fontFamily: AppTypography.fontFamily,
                  ),
                ).animate().fadeIn().scale(),
            ],
          ),
        ],
      ),
    ).animate(target: isMilestone ? 1 : 0).shimmer(duration: 1.seconds, color: AppColors.secondary.withValues(alpha: 0.2));
  }

  void _handleIncrement(WidgetRef ref, TasbihState state) {
    ref.read(tasbihProvider.notifier).increment();
    
    final newCount = state.count + 1;
    final isMilestone = newCount % 33 == 0 || newCount % 100 == 0;

    if (state.isVibrationEnabled) {
      Vibration.hasVibrator().then((hasVibrator) {
        if (hasVibrator == true) {
          if (isMilestone) {
            Vibration.vibrate(duration: 100, amplitude: 255);
          } else {
            Vibration.vibrate(duration: 50);
          }
        } else {
          // Fallback to standard haptics if vibration package fails
          if (isMilestone) {
            HapticFeedback.heavyImpact();
          } else {
            HapticFeedback.mediumImpact();
          }
        }
      });
    }

    if (state.isSoundEnabled && isMilestone) {
      // Play the custom notification sound only at milestones (33, 66, 100, etc.)
      try {
        _audioPlayer.play(AssetSource('audio/notification.mp3'));
      } catch (e) {
        debugPrint('Tasbih notification audio error: $e');
      }
    }
  }

  void _showTasbihLibrary(BuildContext context, WidgetRef ref) {
    final suggestions = [
      'سبحان الله',
      'الحمد لله',
      'لا إله إلا الله',
      'الله أكبر',
      'سبحان الله وبحمده',
      'سبحان الله العظيم',
      'أستغفر الله',
      'أستغفر الله العظيم وأتوب إليه',
      'لا حول ولا قوة إلا بالله',
      'لا إله إلا أنت سبحانك إني كنت من الظالمين',
      'اللهم صل على سيدنا محمد وعلى آله وصحبـه وسلم',
      'سبحان الله والحمد لله ولا إله إلا الله والله أكبر',
      'لا إلهَ إلَّا اللهُ وحدَه لا شريكَ له، له المُلْكُ وله الحمْدُ، وهو على كلِّ شيءٍ قديرٌ',
    ];

    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (context) => Container(
        decoration: const BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
        ),
        padding: EdgeInsets.only(
          left: 24,
          right: 24,
          top: 24,
          bottom: MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: Colors.grey[300],
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            const SizedBox(height: 20),
            const Text('اختر من الأذكار', style: AppTypography.h3),
            const SizedBox(height: 20),
            ListTile(
              leading: const Icon(Icons.add_circle, color: AppColors.primary),
              title: const Text('إضافة ذكر مخصص...', style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
              onTap: () {
                Navigator.pop(context);
                _showCustomTasbihDialog();
              },
            ),
            const Divider(),
            Flexible(
              child: ListView.separated(
                shrinkWrap: true,
                itemCount: suggestions.length,
                separatorBuilder: (context, index) => const Divider(),
                itemBuilder: (context, index) => ListTile(
                  title: Text(suggestions[index], textAlign: TextAlign.right, style: AppTypography.bodyMedium),
                  onTap: () {
                    ref.read(tasbihProvider.notifier).setTasbih(suggestions[index]);
                    Navigator.pop(context);
                  },
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showCustomTasbihDialog() {
    final controller = TextEditingController();
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('إضافة ذكر مخصص', textAlign: TextAlign.right),
        content: TextField(
          controller: controller,
          decoration: const InputDecoration(hintText: 'اكتب الذكر هنا...', border: OutlineInputBorder()),
          textAlign: TextAlign.right,
          autofocus: true,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              if (controller.text.isNotEmpty) {
                ref.read(tasbihProvider.notifier).setTasbih(controller.text);
              }
              Navigator.pop(context);
            },
            child: const Text('تأكيد'),
          ),
        ],
      ),
    );
  }

  void _showGoalDialog() {
    final controller = TextEditingController(text: ref.read(tasbihProvider).dailyGoal.toString());
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تعديل الهدف اليومي', textAlign: TextAlign.right),
        content: TextField(
          controller: controller,
          keyboardType: TextInputType.number,
          decoration: const InputDecoration(hintText: 'مثلاً: 1000', border: OutlineInputBorder()),
          textAlign: TextAlign.center,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(
            onPressed: () {
              final goal = int.tryParse(controller.text);
              if (goal != null && goal > 0) {
                ref.read(tasbihProvider.notifier).setDailyGoal(goal);
              }
              Navigator.pop(context);
            },
            child: const Text('حفظ'),
          ),
        ],
      ),
    );
  }
}

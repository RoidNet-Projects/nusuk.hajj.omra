import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/constants/app_assets.dart';
import '../../../../core/services/ad_service.dart';
import '../providers/currency_provider.dart';

class CurrencyPage extends ConsumerWidget {
  const CurrencyPage({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ratesAsync = ref.watch(currencyRatesProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('سعر الريال اليوم'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: Stack(
        children: [
          // Background Pattern
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),

          Column(
            children: [

              Expanded(
                child: ratesAsync.when(
                  data: (rates) => GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                      crossAxisCount: 2,
                      crossAxisSpacing: 12,
                      mainAxisSpacing: 12,
                      childAspectRatio: 1.1,
                    ),
                    itemCount: rates.length,
                    itemBuilder: (context, index) {
                      final rate = rates[index];
                      return _buildRateCard(context, rate);
                    },
                  ),
                  loading: () => const Center(child: CircularProgressIndicator()),
                  error: (err, stack) => const Center(child: Text('تعذر تحميل البيانات')),
                ),
              ),
                ],
          ),
        ],
      ),
    );
  }

  Widget _buildRateCard(BuildContext context, CurrencyRate rate) {
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: InkWell(
        onTap: () => _showConversionDialog(context, rate),
        borderRadius: BorderRadius.circular(20),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Text(rate.flag, style: const TextStyle(fontSize: 32)),
            const SizedBox(height: 8),
            Text(
              rate.name,
              style: AppTypography.bodyMedium.copyWith(fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 4),
            Text(
              '1 ر.س = ${rate.rate.toStringAsFixed(3)} ${rate.code}',
              style: AppTypography.labelSmall.copyWith(color: AppColors.primary, fontWeight: FontWeight.bold),
            ),
          ],
        ),
      ),
    ).animate().fadeIn(delay: 50.ms).scale();
  }

  Future<void> _showConversionDialog(
      BuildContext context, CurrencyRate rate) async {
    final controller = TextEditingController(text: '100');
    final openedAt = DateTime.now();
    bool isSarToTarget = true;
    bool interacted = false;

    await showDialog<void>(
      context: context,
      builder: (context) => StatefulBuilder(
        builder: (context, setState) => AlertDialog(
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
          title: Text(
            isSarToTarget ? 'تحويل من الريال إلى ${rate.name}' : 'تحويل من ${rate.name} إلى الريال',
            textAlign: TextAlign.center, 
            style: AppTypography.h3
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              TextField(
                controller: controller,
                keyboardType: TextInputType.number,
                textAlign: TextAlign.center,
                decoration: InputDecoration(
                  labelText: isSarToTarget ? 'المبلغ بالريال السعودي' : 'المبلغ بـ ${rate.name}',
                  suffixText: isSarToTarget ? 'ر.س' : rate.code,
                  border: const OutlineInputBorder(),
                ),
                onChanged: (value) => setState(() => interacted = true),
              ),
              const SizedBox(height: 10),
              IconButton(
                onPressed: () {
                  setState(() {
                    interacted = true;
                    isSarToTarget = !isSarToTarget;
                  });
                },
                icon: const Icon(
                  Icons.swap_vert_circle, 
                  color: AppColors.primary,
                  size: 45,
                ).animate(target: isSarToTarget ? 0 : 1).rotate(begin: 0, end: 0.5),
                tooltip: 'تبديل الاتجاه',
              ),
              const SizedBox(height: 10),
              Container(
                padding: const EdgeInsets.all(16),
                decoration: BoxDecoration(
                  color: AppColors.primary.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Text(
                      isSarToTarget 
                        ? ((double.tryParse(controller.text) ?? 0) * rate.rate).toStringAsFixed(2)
                        : ((double.tryParse(controller.text) ?? 0) / rate.rate).toStringAsFixed(2),
                      style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: AppColors.primary),
                    ),
                    const SizedBox(width: 8),
                    Text(
                      isSarToTarget ? rate.code : 'ر.س', 
                      style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)
                    ),
                  ],
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('إغلاق'),
            ),
          ],
        ),
      ),
    );
    controller.dispose();
    // Natural break: the conversion task is complete and its dialog has
    // closed. No ad for merely opening/closing without using it.
    if (interacted &&
        DateTime.now().difference(openedAt) >=
            const Duration(seconds: 5)) {
      AdService.showInterstitial(reason: 'currency_conversion_complete');
    }
  }
}

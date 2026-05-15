import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/constants/app_assets.dart';
import '../providers/currency_provider.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_routes.dart';

class CurrencyExchangeBlock extends ConsumerWidget {
  const CurrencyExchangeBlock({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final ratesAsync = ref.watch(currencyRatesProvider);

    return Container(
      margin: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(24),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      clipBehavior: Clip.antiAlias,
      child: Stack(
        children: [
          // Background Pattern
          Positioned(
            right: -20,
            bottom: -20,
            child: Opacity(
              opacity: 0.05,
              child: Image.asset(
                AppAssets.islamicBg,
                height: 150,
                color: AppColors.primary,
              ),
            ),
          ),
          
          Padding(
            padding: const EdgeInsets.all(20),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                InkWell(
                  onTap: () => context.push(AppRoutes.currency),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      const Row(
                        children: [
                          Icon(Icons.currency_exchange, color: AppColors.primary, size: 20),
                          SizedBox(width: 8),
                          Text(
                            'أسعار الصرف اليوم',
                            style: AppTypography.h3,
                          ),
                        ],
                      ),
                      Row(
                        children: [
                          Text(
                            'عرض الكل',
                            style: AppTypography.labelSmall.copyWith(
                              color: AppColors.secondary,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                          const Icon(Icons.arrow_forward_ios, size: 10, color: AppColors.secondary),
                        ],
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ratesAsync.when(
                  data: (rates) {
                    final displayRates = rates.take(4).toList(); // Show first 4 on home
                    return GridView.builder(
                      shrinkWrap: true,
                      physics: const NeverScrollableScrollPhysics(),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2,
                        crossAxisSpacing: 12,
                        mainAxisSpacing: 12,
                        childAspectRatio: 1.4,
                      ),
                      itemCount: displayRates.length,
                      itemBuilder: (context, index) {
                        final rate = displayRates[index];
                        return _buildRateItem(context, rate);
                      },
                    );
                  },
                  loading: () => const Center(
                    child: Padding(
                      padding: EdgeInsets.all(20),
                      child: CircularProgressIndicator(),
                    ),
                  ),
                  error: (err, stack) => const Center(
                    child: Text('تعذر تحميل البيانات', style: TextStyle(fontSize: 12, color: Colors.red)),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    ).animate().fadeIn(duration: 600.ms).slideY(begin: 0.1, end: 0);
  }

  Widget _buildRateItem(BuildContext context, CurrencyRate rate) {
    return Container(
      decoration: BoxDecoration(
        color: AppColors.background,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.primary.withValues(alpha: 0.1)),
      ),
      child: InkWell(
        onTap: () => _showConversionDialog(context, rate),
        borderRadius: BorderRadius.circular(16),
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  Text(rate.flag, style: const TextStyle(fontSize: 18)),
                  const SizedBox(width: 4),
                  Text(
                    rate.code,
                    style: const TextStyle(
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                      color: AppColors.textPrimary,
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 2),
              Text(
                rate.name,
                style: const TextStyle(fontSize: 9, color: AppColors.textSecondary),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
              const SizedBox(height: 2),
              Text(
                rate.rate.toStringAsFixed(3),
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                  color: AppColors.primary,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showConversionDialog(BuildContext context, CurrencyRate rate) {
    final controller = TextEditingController(text: '100');
    bool isSarToTarget = true;
    
    showDialog(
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
                onChanged: (value) => setState(() {}),
              ),
              const SizedBox(height: 10),
              IconButton(
                onPressed: () {
                  setState(() {
                    isSarToTarget = !isSarToTarget;
                  });
                },
                icon: Icon(
                  isSarToTarget ? Icons.arrow_downward : Icons.arrow_upward, 
                  color: AppColors.primary,
                  size: 30,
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
  }
}

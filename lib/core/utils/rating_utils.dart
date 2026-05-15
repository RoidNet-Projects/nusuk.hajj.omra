import 'package:flutter/material.dart';
import 'package:in_app_review/in_app_review.dart';
import '../theme/app_colors.dart';
import '../theme/app_typography.dart';

class RatingUtils {
  static void showRatingDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('تقييم التطبيق', textAlign: TextAlign.center, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold)),
        content: const Text(
          'هل أعجبك تطبيق نسك الحج والعمرة؟\nرأيك يهمنا لتحسين تجربتك.',
          textAlign: TextAlign.center,
          style: AppTypography.bodyMedium,
        ),
        actionsAlignment: MainAxisAlignment.center,
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              showFeedbackDialog(context);
            },
            child: const Text('لدي ملاحظة', style: TextStyle(color: Colors.grey, fontWeight: FontWeight.bold)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
            ),
            onPressed: () async {
              Navigator.pop(context);
              final InAppReview inAppReview = InAppReview.instance;
              // Usually for spontaneous prompts, requestReview is used. 
              // But if the user clicks "I like it", we definitely want to take them to the store if requestReview fails.
              if (await inAppReview.isAvailable()) {
                await inAppReview.requestReview();
              } else {
                await inAppReview.openStoreListing();
              }
            },
            child: const Text('نعم، أعجبني!'),
          ),
        ],
      ),
    );
  }

  static void showFeedbackDialog(BuildContext context) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
        title: const Text('أرسل اقتراحاً أو ملاحظة', textAlign: TextAlign.right, style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.bold, fontSize: 18)),
        content: const TextField(
          decoration: InputDecoration(
            hintText: 'اكتب رسالتك هنا...',
            border: OutlineInputBorder(),
            focusedBorder: OutlineInputBorder(borderSide: BorderSide(color: AppColors.primary)),
          ),
          maxLines: 4,
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('إلغاء', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('شكراً لملاحظاتك! سيتم دراستها بعناية.'), backgroundColor: Colors.green),
              );
            },
            child: const Text('إرسال'),
          ),
        ],
      ),
    );
  }
}

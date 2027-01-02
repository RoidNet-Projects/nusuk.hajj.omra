import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'dart:async';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/utils/rating_utils.dart';
import '../../../../core/services/ad_service.dart';
import '../../../../core/services/purchase_service.dart';
import '../../../../core/widgets/privacy_dialog.dart';
import '../../../../core/services/app_update_service.dart';
import '../providers/slider_provider.dart';
import '../widgets/currency_exchange_block.dart';
import '../widgets/live_broadcast_block.dart';
import '../../../../core/widgets/ads_widgets.dart';
import '../widgets/cloudflare_banner_slider.dart';

// Modular Widgets
import '../widgets/categories_grid.dart';
import '../widgets/tasbih_banner.dart';
import '../widgets/quick_services.dart';
import '../widgets/affiliate_services_block.dart';

class HomePage extends ConsumerStatefulWidget {
  const HomePage({super.key});

  @override
  ConsumerState<HomePage> createState() => _HomePageState();
}

class _HomePageState extends ConsumerState<HomePage> {
  final ScrollController _scrollController = ScrollController();

  @override
  void initState() {
    super.initState();
    _checkAndRequestReview();
    _checkPrivacyPolicy();
    _checkAppUpdate();
  }

  Future<void> _checkAppUpdate() async {
    // Deferred well past cold start: the Firestore update check must
    // never compete with the first screen (force-update still shows).
    Future<void>.delayed(const Duration(seconds: 8), () {
      if (mounted) {
        AppUpdateService.checkAndShowUpdateDialog(context);
      }
    });
  }

  Future<void> _checkPrivacyPolicy() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final bool isPrivacyAccepted = prefs.getBool('privacy_accepted') ?? false;
      if (!isPrivacyAccepted) {
        if (mounted) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            _showPrivacyDialog();
          });
        }
      }
    } catch (e) {
      debugPrint('Error checking privacy policy: $e');
    }
  }

  void _showPrivacyDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (BuildContext context) {
        return PrivacyDialog(
          onAccept: () async {
            try {
              final prefs = await SharedPreferences.getInstance();
              await prefs.setBool('privacy_accepted', true);
              
              // Safely initialize AdService now that user agreed
              unawaited(AdService.init());
              
              if (context.mounted) {
                Navigator.of(context).pop();
              }
            } catch (e) {
              debugPrint('Error saving privacy acceptance: $e');
            }
          },
        );
      },
    );
  }

  Future<void> _checkAndRequestReview() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      int openCount = prefs.getInt('app_open_count') ?? 0;
      openCount++;
      await prefs.setInt('app_open_count', openCount);

      // Best practice: prompt after a few opens
      if (openCount == 3 || openCount == 10 || openCount == 25) {
        if (mounted) {
          RatingUtils.showRatingDialog(context);
        }
      }
    } catch (e) {
      // Ignore errors to not disrupt user experience
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Precache only the background, after the first frame.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) precacheImage(AssetImage(AppAssets.islamicBg), context);
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final sliderAsync = ref.watch(sliderProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text(AppConfig.appNameAr),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
        actions: [
          IconButton(
            icon: const Icon(Icons.settings),
            onPressed: () => context.push(AppRoutes.settings),
          ),
        ],
      ),
      body: Stack(
        children: [
          // 1. Global Background Pattern
          Positioned.fill(
            child: Image.asset(
              AppAssets.islamicBg,
              fit: BoxFit.cover,
              opacity: const AlwaysStoppedAnimation(0.08),
            ),
          ),

          // 2. Main Scrollable Content
          Positioned.fill(
            child: CustomScrollView(
              controller: _scrollController,
              slivers: [
                // Main Content Container (publisher content first;
                // promotional slider sits below the categories)
                SliverToBoxAdapter(
                  child: Container(
                    width: double.infinity,
                    decoration: const BoxDecoration(
                      color: AppColors.background,
                      borderRadius: BorderRadius.vertical(top: Radius.circular(30)),
                    ),
                    child: Column(
                      children: [
                        SizedBox(height: 10),
                        CategoriesGrid(),
                        SizedBox(height: 16),
                        _PremiumEntry(),
                        SizedBox(height: 16),
                        sliderAsync.when(
                          data: (items) => items.isEmpty
                              ? const SizedBox.shrink()
                              : Padding(
                                  padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                                  child: CloudflareBannerSlider(items: items),
                                ),
                          loading: () => const SizedBox.shrink(),
                          error: (e, s) => const SizedBox.shrink(),
                        ),
                        TasbihBanner(),
                        SizedBox(height: 16),
                        LiveBroadcastBlock(),
                        SizedBox(height: 16),
                        QuickServices(),
                        SizedBox(height: 16),
                        NativeAdBlock(),
                        SizedBox(height: 16),
                        _RewardedDuaEntry(),
                        SizedBox(height: 16),

                        AffiliateServicesBlock(),
                        SizedBox(height: 16),
                        CurrencyExchangeBlock(),
                        SizedBox(height: 40),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}




/// Opt-in rewarded entry: watching a short ad opens a bonus dua.
/// Nothing in the app is locked behind it and it replaces no other ad;
/// hidden for remove-ads owners.
class _RewardedDuaEntry extends StatelessWidget {
  const _RewardedDuaEntry();

  void _tap(BuildContext context) {
    final shown = AdService.showRewardedAd(
      onReward: () {
        if (!context.mounted) return;
        showDialog<void>(
          context: context,
          builder: (context) => AlertDialog(
            title: const Text('دعاء لك'),
            content: const Text(
              'بارك الله فيك. اللهم تقبل منا ومنك صالح الأعمال، '
              'وارزقنا حجًا مبرورًا وسعيًا مشكورًا وذنبًا مغفورًا.',
            ),
            actions: [
              TextButton(
                onPressed: () => Navigator.of(context).pop(),
                child: const Text('آمين'),
              ),
            ],
          ),
        );
      },
    );
    if (!shown && context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('الإعلان غير جاهز بعد، حاول بعد قليل')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.adsRemoved,
      builder: (context, owned, _) {
        if (owned) return const SizedBox.shrink();
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: Card(
            // Prominent opt-in rewarded entry: clear border + large play
            // icon, still plainly optional with nothing locked behind it.
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
              side: const BorderSide(color: AppColors.primary, width: 1.5),
            ),
            child: ListTile(
              leading: const Icon(Icons.play_circle_fill_rounded,
                  color: AppColors.primary, size: 40),
              title: const Text(
                'شاهد إعلانًا قصيرًا وافتح دعاءً لك',
                style: TextStyle(fontWeight: FontWeight.bold),
              ),
              subtitle: const Text('اختياري تمامًا، وكل المحتوى مفتوح للجميع'),
              trailing: const Icon(Icons.arrow_forward_ios, size: 14),
              onTap: () => _tap(context),
            ),
          ),
        );
      },
    );
  }
}


/// Premium package entry: personal plan, safety QR card, dua registry,
/// important photos and certificate. Owners open their package;
/// everyone else sees the value preview first.
class _PremiumEntry extends StatelessWidget {
  const _PremiumEntry();

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<bool>(
      valueListenable: PurchaseService.packageOwned,
      builder: (context, owned, _) {
        return Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16),
          child: InkWell(
            onTap: () => context.push(AppRoutes.premium),
            borderRadius: BorderRadius.circular(20),
            child: Container(
              padding: const EdgeInsets.all(18),
              decoration: BoxDecoration(
                gradient: AppColors.greenGradient,
                borderRadius: BorderRadius.circular(20),
                border: Border.all(color: AppColors.secondary, width: 1.5),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mosque_rounded, size: 44, color: Colors.white),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'باقة نسك لحجك وعمرتك',
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 22,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          owned
                              ? 'خطتي وبطاقة الأمان وسجل الدعاء وشهادتي'
                              : 'خطة شخصية وبطاقة أمان وسجل دعاء وشهادة باسمك',
                          style: const TextStyle(color: Colors.white, fontSize: 16, height: 1.4),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.arrow_forward_ios, color: Colors.white, size: 20),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

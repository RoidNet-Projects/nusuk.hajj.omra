import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/widgets/double_back_to_close.dart';
import '../../../../core/widgets/ads_widgets.dart';
import '../../../../core/providers/ads_provider.dart';
import '../../../../core/services/ad_service.dart';

class MainLayout extends ConsumerWidget {
  final StatefulNavigationShell navigationShell;

  const MainLayout({
    super.key,
    required this.navigationShell,
  });

  void _onTap(BuildContext context, int index) {
    // No interstitial on tab switches: a full-screen ad on plain
    // navigation is unexpected/modified ad behaviour and made thin
    // tabs (empty favourites, tasbih) ad-first. The interstitial keeps
    // one natural-break trigger: opening a substantial article.

    navigationShell.goBranch(
      index,
      initialLocation: true,
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Check if we can pop within the current branch
    final bool canPop = context.canPop();
    // Quran is index 3 in our BottomNavigationBar
    final bool isQuranSection = navigationShell.currentIndex == 3;
    
    // Sync ads state
    WidgetsBinding.instance.addPostFrameCallback((_) {
      ref.read(adsEnabledProvider.notifier).setEnabled(!isQuranSection);
      AdService.setAdsEnabled(!isQuranSection);
    });

    return DoubleBackToCloseWrapper(
      canPop: canPop,
      onPop: () {
        if (context.canPop()) {
          context.pop();
        }
      },
      child: Scaffold(
        body: Column(
          children: [
            Expanded(child: navigationShell),
            if (!isQuranSection) const BannerAdBlock(),
          ],
        ),
        bottomNavigationBar: BottomNavigationBar(
          currentIndex: navigationShell.currentIndex,
          onTap: (index) => _onTap(context, index),
          selectedItemColor: AppColors.primary,
          unselectedItemColor: Colors.grey,
          type: BottomNavigationBarType.fixed,
          items: const [
            BottomNavigationBarItem(icon: Icon(Icons.home), label: 'الرئيسية'),
            BottomNavigationBarItem(icon: Icon(Icons.favorite_border), label: 'المفضلة'),
            BottomNavigationBarItem(icon: Icon(Icons.radio_button_checked), label: 'المسبحة'),
            BottomNavigationBarItem(icon: Icon(Icons.menu_book), label: 'القرآن'),
          ],
        ),
      ),
    );
  }
}

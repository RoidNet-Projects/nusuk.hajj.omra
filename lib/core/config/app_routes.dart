import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../features/home/presentation/pages/main_layout.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/tasbih/presentation/pages/tasbih_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/home/presentation/pages/sub_categories_page.dart';
import '../../features/home/presentation/pages/articles_list_page.dart';
import '../../features/home/presentation/pages/article_detail_page.dart';
import '../../features/home/presentation/pages/favorites_page.dart';
import '../../features/home/domain/content_model.dart';
import '../../features/quran/presentation/pages/surah_list_page.dart';
import '../../features/quran/presentation/pages/mushaf_page_view.dart';
import '../../features/home/presentation/pages/currency_page.dart';
import '../../features/exploration/presentation/pages/exploration_page.dart';
import '../../features/live_stream/presentation/pages/live_stream_page.dart';
import '../../features/home/presentation/pages/affiliates_page.dart';
import '../../features/purchase/presentation/pages/remove_ads_page.dart';
import '../../features/premium/presentation/pages/premium_package_page.dart';
import '../../features/counter/presentation/pages/rounds_counter_page.dart';

class AppRoutes {
  static const String home = '/';
  static const String tasbih = '/tasbih';
  static const String settings = '/settings';
  static const String removeAds = '/remove-ads';
  static const String premium = '/premium-package';
  static const String subCategories = '/sub-categories';
  static const String articlesList = '/articles-list';
  static const String articleDetail = '/article-detail';
  static const String favorites = '/favorites';
  static const String quran = '/quran';
  static const String quranDetail = '/quran/detail';
  static const String exploration = '/exploration';
  static const String currency = '/currency';
  static const String liveStream = '/live-stream';
  static const String affiliates = '/affiliates';
  static const String roundsCounter = '/rounds-counter';

  static final GlobalKey<NavigatorState> _rootNavigatorKey = GlobalKey<NavigatorState>();
  static final GlobalKey<NavigatorState> _homeNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'home');
  static final GlobalKey<NavigatorState> _favoritesNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'favorites');
  static final GlobalKey<NavigatorState> _tasbihNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'tasbih');
  static final GlobalKey<NavigatorState> _quranNavigatorKey = GlobalKey<NavigatorState>(debugLabel: 'quran');

  static final GoRouter router = GoRouter(
    navigatorKey: _rootNavigatorKey,
    initialLocation: home,
    redirect: (context, state) {
      final uri = state.uri;
      if (uri.scheme == 'nusuk' && uri.host == 'dua') {
        final data = uri.queryParameters['d'] ?? '';
        return '$premium?section=2&import=${Uri.encodeComponent(data)}';
      }
      return null;
    },
    routes: [
      StatefulShellRoute.indexedStack(
        builder: (context, state, navigationShell) {
          return MainLayout(navigationShell: navigationShell);
        },
        branches: [
          StatefulShellBranch(
            navigatorKey: _homeNavigatorKey,
            routes: [
              GoRoute(
                path: home,
                builder: (context, state) => const HomePage(),
                routes: [
                  GoRoute(
                    path: 'sub-categories',
                    builder: (context, state) {
                      final category = state.extra as Category;
                      return SubCategoriesPage(category: category);
                    },
                  ),
                  GoRoute(
                    path: 'articles-list',
                    builder: (context, state) {
                      final subCategory = state.extra as SubCategory;
                      return ArticlesListPage(subCategory: subCategory);
                    },
                  ),
                  GoRoute(
                    path: 'article-detail',
                    builder: (context, state) {
                      final article = state.extra as Article;
                      return ArticleDetailPage(article: article);
                    },
                  ),
                ],
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _favoritesNavigatorKey,
            routes: [
              GoRoute(
                path: favorites,
                builder: (context, state) => const FavoritesPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _tasbihNavigatorKey,
            routes: [
              GoRoute(
                path: tasbih,
                builder: (context, state) => const TasbihPage(),
              ),
            ],
          ),
          StatefulShellBranch(
            navigatorKey: _quranNavigatorKey,
            routes: [
              GoRoute(
                path: quran,
                builder: (context, state) => const SurahListPage(),
              ),
            ],
          ),
        ],
      ),
      GoRoute(
        path: removeAds,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RemoveAdsPage(),
      ),
      GoRoute(
        path: premium,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => PremiumPackagePage(
          initialSection: int.tryParse(state.uri.queryParameters['section'] ?? '') ?? 0,
          importData: state.uri.queryParameters['import'],
        ),
      ),
      GoRoute(
        path: settings,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: exploration,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const ExplorationPage(),
      ),
      GoRoute(
        path: currency,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const CurrencyPage(),
      ),
      GoRoute(
        path: liveStream,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const LiveStreamPage(),
      ),
      GoRoute(
        path: affiliates,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const AffiliatesPage(),
      ),
      GoRoute(
        path: roundsCounter,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) => const RoundsCounterPage(),
      ),
      GoRoute(
        path: quranDetail,
        parentNavigatorKey: _rootNavigatorKey,
        builder: (context, state) {
          final initialPage = state.extra as int;
          return MushafPageView(initialPage: initialPage);
        },
      ),
    ],
  );
}

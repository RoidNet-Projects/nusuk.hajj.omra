import 'package:go_router/go_router.dart';
import '../../features/home/presentation/pages/home_page.dart';
import '../../features/tasbih/presentation/pages/tasbih_page.dart';
import '../../features/settings/presentation/pages/settings_page.dart';
import '../../features/home/presentation/pages/sub_categories_page.dart';
import '../../features/home/presentation/pages/articles_list_page.dart';
import '../../features/home/presentation/pages/article_detail_page.dart';
import '../../features/home/domain/content_model.dart';

class AppRoutes {
  static const String home = '/';
  static const String tasbih = '/tasbih';
  static const String settings = '/settings';
  static const String subCategories = '/sub-categories';
  static const String articlesList = '/articles-list';
  static const String articleDetail = '/article-detail';

  static final GoRouter router = GoRouter(
    initialLocation: home,
    routes: [
      GoRoute(
        path: home,
        builder: (context, state) => const HomePage(),
      ),
      GoRoute(
        path: tasbih,
        builder: (context, state) => const TasbihPage(),
      ),
      GoRoute(
        path: settings,
        builder: (context, state) => const SettingsPage(),
      ),
      GoRoute(
        path: subCategories,
        builder: (context, state) {
          final category = state.extra as Category;
          return SubCategoriesPage(category: category);
        },
      ),
      GoRoute(
        path: articlesList,
        builder: (context, state) {
          final subCategory = state.extra as SubCategory;
          return ArticlesListPage(subCategory: subCategory);
        },
      ),
      GoRoute(
        path: articleDetail,
        builder: (context, state) {
          final article = state.extra as Article;
          return ArticleDetailPage(article: article);
        },
      ),
    ],
  );
}

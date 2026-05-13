import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';

final Category importantSitesCategory = Category(
  id: 'important_sites',
  title: 'مواقع هامة',
  icon: AppAssets.catImportantSites,
  subCategories: [
    SubCategory(
      id: 'makkah_sites',
      title: 'مواقع في مكة',
      articles: [
        Article(
          id: 'site_1',
          title: 'موقع تجريبي',
          content: 'وصف الموقع يكتب هنا...',
        ),
      ],
    ),
  ],
);

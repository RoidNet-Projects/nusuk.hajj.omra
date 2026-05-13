import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';
import 'articles/makkah_sites.dart';
import 'articles/madinah_sites.dart';

final Category importantSitesCategory = Category(
  id: 'important_sites',
  title: 'مواقع هامة',
  icon: AppAssets.catImportantSites,
  subCategories: [
    SubCategory(
      id: 'makkah_sites',
      title: 'أماكن يمكن زيارتها في مكة',
      articles: [
        Article(id: 'makkah_sites_art', title: 'أماكن يمكن زيارتها في مكة', content: makkahSitesContent),
      ],
    ),
    SubCategory(
      id: 'madinah_sites',
      title: 'أماكن يمكن زيارتها في المدينة',
      articles: [
        Article(id: 'madinah_sites_art', title: 'أماكن يمكن زيارتها في المدينة', content: madinahSitesContent),
      ],
    ),
  ],
);

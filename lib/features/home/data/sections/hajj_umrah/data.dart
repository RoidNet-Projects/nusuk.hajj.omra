import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';
import 'articles/ihram.dart';
import 'articles/tawaf.dart';

final Category hajjUmrahCategory = Category(
  id: 'hajj_umrah',
  title: 'الحج والعمرة',
  icon: AppAssets.catHajjUmrah,
  subCategories: [
    SubCategory(
      id: 'hajj_steps',
      title: 'خطوات الحج',
      articles: [
        Article(
          id: 'ihram',
          title: 'الإحرام',
          content: ihramContent,
        ),
        Article(
          id: 'tawaf',
          title: 'الطواف',
          content: tawafContent,
        ),
      ],
    ),
  ],
);

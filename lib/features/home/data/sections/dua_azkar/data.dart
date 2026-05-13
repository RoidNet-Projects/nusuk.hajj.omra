import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';
import 'articles/morning.dart';

final Category duaAzkarCategory = Category(
  id: 'dua_azkar',
  title: 'دعاء وأذكار',
  icon: AppAssets.catDuaAzkar,
  subCategories: [
    SubCategory(
      id: 'daily_azkar',
      title: 'أذكار اليوم والليل',
      articles: [
        Article(
          id: 'morning',
          title: 'أذكار الصباح',
          content: morningAzkarContent,
        ),
      ],
    ),
  ],
);

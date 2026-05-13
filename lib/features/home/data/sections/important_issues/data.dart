import '../../../domain/content_model.dart';
import '../../../../../core/constants/app_assets.dart';

final Category importantIssuesCategory = Category(
  id: 'important_issues',
  title: 'مسائل هامة',
  icon: AppAssets.catImportantIssues,
  subCategories: [
    SubCategory(
      id: 'general_issues',
      title: 'مسائل عامة',
      articles: [
        Article(
          id: 'issue_1',
          title: 'مسألة تجريبية',
          content: 'محتوى المسألة يكتب هنا...',
        ),
      ],
    ),
  ],
);

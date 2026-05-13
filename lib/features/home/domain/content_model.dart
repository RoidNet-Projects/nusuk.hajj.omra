class Category {
  final String id;
  final String title;
  final String icon;
  final List<SubCategory> subCategories;

  Category({
    required this.id,
    required this.title,
    required this.icon,
    required this.subCategories,
  });
}

class SubCategory {
  final String id;
  final String title;
  final List<Article> articles;

  SubCategory({
    required this.id,
    required this.title,
    required this.articles,
  });
}

class Article {
  final String id;
  final String title;
  final String content;

  Article({
    required this.id,
    required this.title,
    required this.content,
  });
}

class VirtualTour {
  final String title;
  final String description;
  final String url;
  final String imageUrl;

  const VirtualTour({
    required this.title,
    required this.description,
    required this.url,
    required this.imageUrl,
  });
}

const List<VirtualTour> virtualTours = [
  VirtualTour(
    title: 'المسجد الحرام - مكة',
    description: 'جولة بانورامية في الكعبة المشرفة والصحن',
    url: 'https://maps.app.goo.gl/9z8v5FNpEmawSxhN7',
    imageUrl: 'assets/icons/makka.webp',
  ),
  VirtualTour(
    title: 'المسجد النبوي - المدينة',
    description: 'استكشف المسجد النبوي الشريف والروضة',
    url: 'https://maps.app.goo.gl/7nH6MoU3iQ64DjnLA',
    imageUrl: 'assets/icons/maddina.webp',
  ),
  VirtualTour(
    title: 'الصفا والمروة',
    description: 'جولة في المسعى بين الصفا والمروة',
    url: 'https://maps.app.goo.gl/4YuisHTVnxayz7u17',
    imageUrl: 'assets/icons/safa.webp',
  ),
  VirtualTour(
    title: 'جبل عرفات',
    description: 'مشهد بانورامي من صعيد عرفات الطاهر',
    url: 'https://maps.app.goo.gl/iXAgir7iGhA5u2gc8',
    imageUrl: 'assets/icons/arafat.webp',
  ),
  VirtualTour(
    title: 'باب البقيع',
    description: 'جولة عند مدخل البقيع في المدينة المنورة',
    url: 'https://maps.app.goo.gl/8bfUiFW5ADYbuVdH8',
    imageUrl: 'assets/icons/bab.webp',
  ),
  VirtualTour(
    title: 'مسجد قباء',
    description: 'أول مسجد أسس في الإسلام',
    url: 'https://maps.app.goo.gl/S3rHdgKpi8GyqEtU9',
    imageUrl: 'assets/icons/koba.webp',
  ),
];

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
    imageUrl: 'https://images.pexels.com/photos/4159511/pexels-photo-4159511.jpeg?auto=compress&cs=tinysrgb&w=800',
  ),
  VirtualTour(
    title: 'المسجد النبوي - المدينة',
    description: 'استكشف المسجد النبوي الشريف والروضة',
    url: 'https://maps.app.goo.gl/7nH6MoU3iQ64DjnLA',
    imageUrl: 'https://images.pexels.com/photos/17226505/pexels-photo-17226505/free-photo-of-mosque-in-medina-saudi-arabia.jpeg?auto=compress&cs=tinysrgb&w=800',
  ),
  VirtualTour(
    title: 'جبل الرحمة - عرفات',
    description: 'مشهد بانورامي من صعيد عرفات الطاهر',
    url: 'https://maps.app.goo.gl/iXAgir7iGhA5u2gc8',
    imageUrl: 'https://images.unsplash.com/photo-1565715883258-294711388145?q=80&w=800&auto=format&fit=crop',
  ),
  VirtualTour(
    title: 'الروضة الشريفة',
    description: 'جولة خاصة داخل الروضة الشريفة',
    url: 'https://vr.qurancomplex.gov.sa/msq/',
    imageUrl: 'https://images.pexels.com/photos/15858013/pexels-photo-15858013/free-photo-of-interior-of-the-prophet-s-mosque-in-medina.jpeg?auto=compress&cs=tinysrgb&w=800',
  ),
  VirtualTour(
    title: 'الصفا والمروة',
    description: 'جولة في المسعى بين الصفا والمروة',
    url: 'https://maps.app.goo.gl/4YuisHTVnxayz7u17',
    imageUrl: 'https://images.pexels.com/photos/4159511/pexels-photo-4159511.jpeg?auto=compress&cs=tinysrgb&w=800',
  ),
  VirtualTour(
    title: 'باب البقيع',
    description: 'جولة عند مدخل البقيع في المدينة المنورة',
    url: 'https://maps.app.goo.gl/8bfUiFW5ADYbuVdH8',
    imageUrl: 'https://images.pexels.com/photos/17226505/pexels-photo-17226505/free-photo-of-mosque-in-medina-saudi-arabia.jpeg?auto=compress&cs=tinysrgb&w=800',
  ),
  VirtualTour(
    title: 'مسجد قباء',
    description: 'أول مسجد أسس في الإسلام',
    url: 'https://maps.app.goo.gl/S3rHdgKpi8GyqEtU9',
    imageUrl: 'https://images.pexels.com/photos/17226505/pexels-photo-17226505/free-photo-of-mosque-in-medina-saudi-arabia.jpeg?auto=compress&cs=tinysrgb&w=800',
  ),
];

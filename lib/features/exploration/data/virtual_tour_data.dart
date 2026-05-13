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
    title: 'المسجد الحرام',
    description: 'جولة بانورامية في أرجاء بيت الله الحرام',
    url: 'https://www.p360.it/makkah/',
    imageUrl: 'https://images.unsplash.com/photo-1591604129939-f1efa4d9f7fa?q=80&w=1000&auto=format&fit=crop',
  ),
  VirtualTour(
    title: 'المسجد النبوي الشريف',
    description: 'استكشف الروضة الشريفة وتفاصيل المسجد النبوي',
    url: 'https://vr.qurancomplex.gov.sa/msq/',
    imageUrl: 'https://images.unsplash.com/photo-1591604466107-ec97de577aff?q=80&w=1000&auto=format&fit=crop',
  ),
  VirtualTour(
    title: 'جبل الرحمة - عرفات',
    description: 'إطلالة 360 درجة من فوق جبل الرحمة',
    url: 'https://360riyadh.com/panos/makkah/arafat/',
    imageUrl: 'https://images.unsplash.com/photo-1565715883258-294711388145?q=80&w=1000&auto=format&fit=crop',
  ),
];

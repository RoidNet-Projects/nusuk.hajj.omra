class AffiliateOffer {
  final String title;
  final String description;
  final String imageUrl;
  final String linkUrl;
  final String? promoCode;

  const AffiliateOffer({
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.linkUrl,
    this.promoCode,
  });
}

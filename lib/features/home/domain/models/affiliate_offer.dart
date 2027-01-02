class AffiliateOffer {
  final String title;
  final String description;
  final String imageUrl;
  final List<String> providerLogos;
  final String? linkUrl;
  final String? promoCode;

  const AffiliateOffer({
    required this.title,
    required this.description,
    required this.imageUrl,
    required this.providerLogos,
    this.linkUrl,
    this.promoCode,
  });

  static const List<AffiliateOffer> allOffers = [
    AffiliateOffer(
      title: 'شرائح الاتصال (eSIM)',
      description: 'إنترنت سريع وموثوق في السعودية',
      imageUrl: 'assets/images/affiliates/sim.webp',
      providerLogos: [
        'assets/images/affiliates/logos/airalo.svg',
        'assets/images/affiliates/logos/yesim.svg',
        'assets/images/affiliates/logos/saily.svg'
      ],
      linkUrl: null,
    ),
    AffiliateOffer(
      title: 'تكاسي ومواصلات',
      description: 'خصم 5% خاص بمستخدمي تطبيق نسك الحج والعمرة مع كود TPO5',
      imageUrl: 'assets/images/affiliates/taksi.webp',
      providerLogos: ['assets/images/affiliates/logos/kiwitaxi.svg'],
      linkUrl: 'https://kiwitaxi.tpx.lt/AhGbZUgG',
      promoCode: 'TPO5',
    ),
    AffiliateOffer(
      title: 'تعويضات الطيران',
      description: 'تأخرت رحلتك أو ألغيت؟ احصل على تعويضات تصل حتى 600 يورو',
      imageUrl: 'assets/images/affiliates/forget.webp',
      providerLogos: ['assets/images/affiliates/logos/airhelp.svg'],
      linkUrl: 'https://airhelp.tpx.lt/XRCQyEre',
    ),
    AffiliateOffer(
      title: 'تأجير السيارات',
      description: 'خيارات متعددة من السيارات تناسبك',
      imageUrl: 'assets/images/affiliates/car.webp',
      providerLogos: [
        'assets/images/affiliates/logos/economybookings.svg',
        'assets/images/affiliates/logos/getrentacar.svg'
      ],
      linkUrl: null,
    ),
    AffiliateOffer(
      title: 'سيارة مع سائق',
      description: 'تنقلات مريحة وآمنة لرحلتك',
      imageUrl: 'assets/images/affiliates/driver.webp',
      providerLogos: ['assets/images/affiliates/logos/gettransfer.svg'],
      linkUrl: 'https://gettransfer.tpx.lt/2AcviV4X',
    ),
    AffiliateOffer(
      title: 'استقبال من المطار',
      description: 'تنقلات مريحة من وإلى المطار',
      imageUrl: 'assets/images/affiliates/driver.webp',
      providerLogos: ['assets/images/affiliates/logos/welcome.svg'],
      linkUrl: 'https://tpx.lt/k6tu3fRT',
    ),
    // Hotel card removed 2027-01-02: Hotellook program closed/inactive,
    // so its link cannot earn. Restore only with an active hotel program
    // link (Booking.com / Agoda / Trip.com via Travelpayouts).
    AffiliateOffer(
      title: 'تخزين الشنط',
      description: 'اترك شنطك بأمان وتجول بحرية حتى موعد رحلتك',
      imageUrl: 'assets/images/affiliates/luggage.webp',
      providerLogos: ['assets/images/affiliates/logos/radicalstorage.svg'],
      linkUrl: 'https://radicalstorage.tpx.lt/72YhRUxI',
    ),
    AffiliateOffer(
      title: 'حجوزات الطيران',
      description: 'احصل على أفضل أسعار تذاكر الطيران',
      imageUrl: 'assets/images/affiliates/flight.webp',
      providerLogos: ['assets/images/affiliates/logos/aviasales.svg'],
      linkUrl: 'https://aviasales.tpx.lt/5d6cHtBu',
    ),
  ];
}

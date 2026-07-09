class AppConfig {
  static const String appNameAr = 'نسك الحج والعمرة';
  static const String appNameEn = 'Nusuk Hajj & Omra';
  static const String packageName = 'com.roidnet.nusuk.hajj.omra';

  static String get packageSuffix => packageName.replaceFirst('com.roidnet.', '');

  static const bool supportsHuawei = true;
  static const bool isReligiousApp = true;

  static const String feedbackCollection = 'feedback';

  // Slider API
  static const String sliderImagesBaseUrl = 'https://pub-6392e44d0ed64540a385fe9f890e0160.r2.dev/ads/';
  static const String sliderUrl = '${sliderImagesBaseUrl}ads_config.json';

  static String get privacyPolicyUrl =>
      'https://roidnet.com/links/app-privacy.html?utm_source=$packageSuffix';
  static String get termsOfUseUrl =>
      'https://roidnet.com/links/app-terms.html?utm_source=$packageSuffix';
  static String get iqraUrl =>
      'https://roidnet.com/links/iqra.html?utm_source=$packageSuffix';
  static String get appsUrl =>
      'https://roidnet.com/links/apps.html?utm_source=$packageSuffix';
  static String get appStoreUrl =>
      'https://play.google.com/store/apps/details?id=$packageName';
  static String get roidnetUrl => 'https://roidnet.com/';
  static String get whatsappNumber => '905510185488';
  static String get whatsappUrl => 'https://wa.me/$whatsappNumber';
  
  static String getWhatsappUrl(String languageCode) {
    final isArabic = languageCode == 'ar';
    final appName = isArabic ? appNameAr : appNameEn;
    final message = isArabic
        ? 'السلام عليكم، أنا قادم من تطبيق ($appName) وأرغب في الاستفسار عن خدمات تطوير التطبيقات مخصصة.'
        : 'Hello, I am coming from ($appName) app and I want to inquire about custom app development services.';
    return 'https://wa.me/$whatsappNumber?text=${Uri.encodeComponent(message)}';
  }
  static String get whatsappChannelUrl =>
      'https://roidnet.com/l/wa-channel/?utm_source=$packageSuffix';
  static const String supportEmail = 'info@roidnet.com';
  static const String developerName = 'RoidNet';
}

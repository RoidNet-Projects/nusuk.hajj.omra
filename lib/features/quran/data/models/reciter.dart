/// قارئ (مُجوّد) من الـ CDN الموحّد islamic.network.
///
/// الرابط يُبنى من: identifier + bitrate + رقم الآية الشامل (1-6236).
class Reciter {
  /// المعرّف على الـ CDN، مثل `ar.alafasy`.
  final String id;

  /// الاسم بالعربية للعرض.
  final String name;

  /// الجودة المُثلى المتاحة (128 أو 64).
  final int bitrate;

  const Reciter({
    required this.id,
    required this.name,
    required this.bitrate,
  });
}

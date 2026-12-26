/// علامة نهاية الآية (U+06DD) وأرقامها العربية-الهندية.
///
/// النص المعتمد من quran.ws لا يحمل علامة نهاية الآية داخل نص الآية، فتُبنى هنا
/// عند العرض: البيانات تبقى مطابقة للملف المعتمد بايت ببايت، والعلامة عرض فقط.
library;

/// علامة نهاية الآية في المصحف: يُرسم الرقم داخل حلقة العلامة.
const String endOfAyahSign = '\u06DD';

const List<String> _arabicIndicDigits = [
  '\u0660', '\u0661', '\u0662', '\u0663', '\u0664',
  '\u0665', '\u0666', '\u0667', '\u0668', '\u0669',
];

/// رقم الآية بالأرقام العربية-الهندية داخل حلقة U+06DD.
/// مثال: 1 ← ۝١، و255 ← ۝٢٥٥
String ayahMarker(int ayah) {
  final buffer = StringBuffer(endOfAyahSign);
  for (final unit in ayah.toString().codeUnits) {
    buffer.write(_arabicIndicDigits[unit - 0x30]);
  }
  return buffer.toString();
}

/// يطابق علامة نهاية الآية مع أرقامها، ويُستخدم لتثبيت نقر الآية ومشغّل الصوت.
final RegExp verseEndRegex = RegExp('\u06DD[\u0660-\u0669]+');

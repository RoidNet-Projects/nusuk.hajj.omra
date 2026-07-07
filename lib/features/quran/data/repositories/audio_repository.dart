import 'package:connectivity_plus/connectivity_plus.dart';
import '../models/reciter.dart';

/// مستودع التلاوة الصوتية عبر CDN موحّد (islamic.network / AlQuran Cloud).
///
/// الرابط: `https://cdn.islamic.network/quran/audio/{bitrate}/{edition}/{N}.mp3`
/// حيث N = رقم الآية الشامل (1..6236) محسوب من (سورة، آية) عبر جدول إزاحة.
///
/// 26 قارئاً عربياً متوفّراً، كل واحد بأفضل جودة متاحة له (128 أو 64).
class AudioRepository {
  static const _baseCdn = 'https://cdn.islamic.network/quran/audio';

  /// قائمة القرّاء العربية المتوفرة (26 قارئاً).
  /// السديس أولاً لأنه القارئ الافتراضي للتطبيق.
  static const reciters = <Reciter>[
    Reciter(id: 'ar.abdurrahmaansudais', name: 'عبدالرحمن السديس', bitrate: 64),
    Reciter(id: 'ar.alafasy', name: 'مشاري راشد العفاسي', bitrate: 128),
    Reciter(id: 'ar.mahermuaiqly', name: 'ماهر المعيقلي', bitrate: 128),
    Reciter(id: 'ar.minshawi', name: 'محمد صديق المنشاوي', bitrate: 128),
    Reciter(id: 'ar.minshawimujawwad', name: 'محمد صديق المنشاوي (مجوّد)', bitrate: 64),
    Reciter(id: 'ar.husary', name: 'محمود خليل الحصري', bitrate: 128),
    Reciter(id: 'ar.husarymujawwad', name: 'محمود خليل الحصري (مجوّد)', bitrate: 128),
    Reciter(id: 'ar.shaatree', name: 'أبو بكر الشاطري', bitrate: 128),
    Reciter(id: 'ar.abdulbasitmurattal', name: 'عبد الباسط عبد الصمد (مرتل)', bitrate: 64),
    Reciter(id: 'ar.ahmedajamy', name: 'أحمد بن علي العجمي', bitrate: 128),
    Reciter(id: 'ar.hudhaify', name: 'علي بن عبدالرحمن الحذيفي', bitrate: 128),
    Reciter(id: 'ar.muhammadjibreel', name: 'محمد جبريل', bitrate: 128),
    Reciter(id: 'ar.muhammadayyoub', name: 'محمد أيوب', bitrate: 128),
    Reciter(id: 'ar.saoodshuraym', name: 'سعود الشريم', bitrate: 64),
    Reciter(id: 'ar.abdulsamad', name: 'عبدالباسط عبدالصمد', bitrate: 64),
    Reciter(id: 'ar.abdullahbasfar', name: 'عبد الله بصفر', bitrate: 64),
    Reciter(id: 'ar.aymanswoaid', name: 'أيمن سويد', bitrate: 64),
    Reciter(id: 'ar.hanirifai', name: 'هاني الرفاعي', bitrate: 64),
    // نسخ بديلة لبعض القرّاء (تسجيل مختلف)
    Reciter(id: 'ar.alafasy-2', name: 'مشاري العفاسي (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.mahermuaiqly-2', name: 'ماهر المعيقلي (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.minshawi-2', name: 'المنشاوي (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.husary-2', name: 'الحصري (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.husarymujawwad-2', name: 'الحصري المجوّد (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.hudhaify-2', name: 'الحذيفي (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.muhammadayyoub-2', name: 'محمد أيوب (تسجيل بديل)', bitrate: 128),
    Reciter(id: 'ar.muhammadjibreel-2', name: 'محمد جبريل (تسجيل بديل)', bitrate: 128),
  ];

  /// القارئ الافتراضي (السديس).
  static const defaultReciterId = 'ar.abdurrahmaansudais';

  /// يجد قارئاً بمعرّفه.
  Reciter reciterById(String id) =>
      reciters.firstWhere((r) => r.id == id, orElse: () => reciters.first);

  // ── جدول إزاحة بداية كل سورة (114 قيمة) ──
  // globalAyahNumber(surah, ayah) = _surahStartOffset[surah-1] + ayah - 1
  // مولّد من بياناتنا المُتحقّقة (6236 آية). تحقق ذهبي: البقرة 255 → 262.
  static const _surahStartOffset = <int>[
    1, 8, 294, 494, 670, 790, 955, 1161, 1236, 1365, 1474, 1597, 1708, 1751,
    1803, 1902, 2030, 2141, 2251, 2349, 2484, 2596, 2674, 2792, 2856, 2933,
    3160, 3253, 3341, 3410, 3470, 3504, 3534, 3607, 3661, 3706, 3789, 3971,
    4059, 4134, 4219, 4273, 4326, 4415, 4474, 4511, 4546, 4584, 4613, 4631,
    4676, 4736, 4785, 4847, 4902, 4980, 5076, 5105, 5127, 5151, 5164, 5178,
    5189, 5200, 5218, 5230, 5242, 5272, 5324, 5376, 5420, 5448, 5476, 5496,
    5552, 5592, 5623, 5673, 5713, 5759, 5801, 5830, 5849, 5885, 5910, 5932,
    5949, 5968, 5994, 6024, 6044, 6059, 6080, 6091, 6099, 6107, 6126, 6131,
    6139, 6147, 6158, 6169, 6177, 6180, 6189, 6194, 6198, 6205, 6208, 6214,
    6217, 6222, 6226, 6231
  ];

  /// يحوّل (سورة، آية) إلى رقم الآية الشامل (1..6236).
  int globalAyahNumber(int surah, int ayah) =>
      _surahStartOffset[surah - 1] + ayah - 1;

  /// يبني رابط تلاوة آية محددة لقارئ محدّد.
  String urlFor(String reciterId, int surah, int ayah) {
    final r = reciterById(reciterId);
    final n = globalAyahNumber(surah, ayah);
    return '$_baseCdn/${r.bitrate}/${r.id}/$n.mp3';
  }

  /// يفحص اتصال الإنترنت. يُرجع true إن وُجد اتصال فعلي (وليس "none").
  Future<bool> hasConnection() async {
    final results = await Connectivity().checkConnectivity();
    return results.any((r) => r != ConnectivityResult.none);
  }
}

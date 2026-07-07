import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import '../../domain/models/surah.dart';
import '../../domain/models/quran_page.dart';

class QuranRepository {
  Map<String, dynamic>? _cachedData;

  /// Pre-parsed QuranPage objects — built once, reused forever.
  final Map<int, QuranPage> _parsedPages = {};

  static const Map<int, int> _surahVerseCounts = {
    1: 7, 2: 286, 3: 200, 4: 176, 5: 120, 6: 165, 7: 206, 8: 75, 9: 129, 10: 109,
    11: 123, 12: 111, 13: 43, 14: 52, 15: 99, 16: 128, 17: 111, 18: 110, 19: 98, 20: 135,
    21: 112, 22: 78, 23: 118, 24: 64, 25: 77, 26: 227, 27: 93, 28: 88, 29: 69, 30: 60,
    31: 34, 32: 30, 33: 73, 34: 54, 35: 45, 36: 83, 37: 182, 38: 88, 39: 75, 40: 85,
    41: 54, 42: 53, 43: 89, 44: 59, 45: 37, 46: 35, 47: 38, 48: 29, 49: 18, 50: 45,
    51: 60, 52: 49, 53: 62, 54: 55, 55: 78, 56: 96, 57: 29, 58: 22, 59: 24, 60: 13,
    61: 14, 62: 11, 63: 11, 64: 18, 65: 12, 66: 12, 67: 30, 68: 52, 69: 52, 70: 44,
    71: 28, 72: 28, 73: 20, 74: 56, 75: 40, 76: 31, 77: 50, 78: 40, 79: 46, 80: 42,
    81: 29, 82: 19, 83: 36, 84: 25, 85: 22, 86: 17, 87: 19, 88: 26, 89: 30, 90: 20,
    91: 15, 92: 21, 93: 11, 94: 8, 95: 8, 96: 19, 97: 5, 98: 8, 99: 8, 100: 11,
    101: 11, 102: 8, 103: 3, 104: 9, 105: 5, 106: 4, 107: 7, 108: 3, 109: 6, 110: 3,
    111: 5, 112: 4, 113: 5, 114: 6,
  };

  Future<void> _loadData() async {
    if (_cachedData != null) return;
    final String response = await rootBundle.loadString('assets/quran_pages.json');
    _cachedData = await compute(_parseJsonQuran, response);
  }

  Future<List<Surah>> getSurahsFromData() async {
    await _loadData();
    Map<int, Surah> surahs = {};
    _cachedData!.forEach((pageStr, data) {
      final int page = int.parse(pageStr);
      final List verses = data['verses'];
      for (var v in verses) {
        int id = v['surah'] as int;
        if (!surahs.containsKey(id)) {
          surahs[id] = Surah(
            id: id,
            name: v['surahName'] as String,
            transliteration: '',
            translation: '',
            type: '',
            totalVerses: _surahVerseCounts[id] ?? 0,
            startPage: page,
          );
        }
      }
    });
    
    final list = surahs.values.toList();
    list.sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  QuranPage getPageSync(int pageNumber) {
    if (_cachedData == null) {
      throw Exception('Data not loaded yet');
    }

    // Return cached page if already parsed
    return _parsedPages.putIfAbsent(pageNumber, () {
      final pageData = _cachedData![pageNumber.toString()] as Map<String, dynamic>;

      final verses = (pageData['verses'] as List).map((v) {
        final surahId = v['surah'] as int;
        return QuranVerse.fromJson(
          v as Map<String, dynamic>,
          totalVerses: _surahVerseCounts[surahId],
        );
      }).toList();

      return QuranPage(
        pageNumber: pageNumber,
        verses: verses,
      );
    });
  }

  Future<QuranPage> getPage(int pageNumber) async {
    await _loadData();
    return getPageSync(pageNumber);
  }

  /// خريطة "surah:ayah" -> رقم الصفحة (تُبنى مرة واحدة بشكل كسول)
  Map<String, int>? _ayahToPage;

  /// يُرجع رقم الصفحة التي تحتوي آية محددة، أو null.
  /// يفيد للانتقال السريع من آية متشابهة إلى صفحتها في المصحف.
  int? findPageForAyah(int surah, int ayah) {
    if (_cachedData == null) return null;
    _ayahToPage ??= _buildAyahToPageMap();
    return _ayahToPage!['$surah:$ayah'];
  }

  Map<String, int> _buildAyahToPageMap() {
    final map = <String, int>{};
    _cachedData!.forEach((pageStr, data) {
      final page = int.parse(pageStr);
      final verses = data['verses'] as List;
      for (final v in verses) {
        // أول ظهور يكفي (الآية تظهر في صفحتها الأصلية)
        final key = '${v['surah']}:${v['ayah']}';
        map.putIfAbsent(key, () => page);
      }
    });
    return map;
  }
}

// Top-level function for compute
Map<String, dynamic> _parseJsonQuran(String text) {
  return jsonDecode(text) as Map<String, dynamic>;
}

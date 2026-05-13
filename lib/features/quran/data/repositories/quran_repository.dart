import 'dart:convert';
import 'package:flutter/services.dart';
import '../../domain/models/surah.dart';
import '../../domain/models/quran_page.dart';

class QuranRepository {
  Map<String, dynamic>? _cachedData;

  Future<void> _loadData() async {
    if (_cachedData != null) return;
    final String response = await rootBundle.loadString('assets/quran_pages.json');
    _cachedData = json.decode(response);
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
            total_verses: 0,
            startPage: page,
          );
        }
      }
    });
    
    final list = surahs.values.toList();
    list.sort((a, b) => a.id.compareTo(b.id));
    return list;
  }

  Future<QuranPage> getPage(int pageNumber) async {
    await _loadData();
    final pageData = _cachedData![pageNumber.toString()];
    return QuranPage.fromJson(pageNumber, pageData as Map<String, dynamic>);
  }
}

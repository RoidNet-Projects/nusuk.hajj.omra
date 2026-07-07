import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../domain/models/mutashabihat.dart';

/// مستودع بيانات المتشابهات.
/// يبني خريطة بحث O(1) للوصول السريع لآية معينة.
class MutashabihatRepository {
  MutashabihatData? _data;
  /// خريطة "surah:ayah" -> قائمة الآيات المتشابهة
  Map<String, List<SimilarAyah>> _lookup = {};
  bool _isLoading = false;
  String? _error;

  bool get isLoaded => _data != null;
  bool get isLoading => _isLoading;
  String? get error => _error;
  MutashabihatData? get data => _data;

  Future<void> load() async {
    if (_data != null || _isLoading) return;
    _isLoading = true;
    _error = null;
    try {
      final jsonString = await rootBundle.loadString('assets/mutashabihat.json');
      final json = await compute(_parseJsonMutashabihat, jsonString) as Map<String, dynamic>;
      _data = MutashabihatData.fromJson(json);
      _buildLookup();
    } catch (e) {
      _error = 'فشل تحميل بيانات المتشابهات: $e';
    } finally {
      _isLoading = false;
    }
  }

  void _buildLookup() {
    _lookup = {};
    for (final entry in _data!.entries) {
      _lookup['${entry.surah}:${entry.ayah}'] = entry.similar;
    }
  }

  /// الآيات المتشابهة لآية معينة (بحث فوري O(1))
  List<SimilarAyah> findSimilar(int surah, int ayah) {
    return _lookup['$surah:$ayah'] ?? const [];
  }

  /// هل توجد متشابهات لهذه الآية؟
  bool hasSimilar(int surah, int ayah) {
    final list = _lookup['$surah:$ayah'];
    return list != null && list.isNotEmpty;
  }

  /// عدد المتشابهات
  int similarCount(int surah, int ayah) => findSimilar(surah, ayah).length;
}

// Top-level function for compute
Map<String, dynamic> _parseJsonMutashabihat(String text) {
  return jsonDecode(text) as Map<String, dynamic>;
}
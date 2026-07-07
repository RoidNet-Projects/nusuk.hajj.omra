import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart' show rootBundle;
import '../../domain/models/tafsir.dart';

/// مستودع تفسير السعدي.
/// يحل توجيهات الآيات (redirects) وقت التشغيل للوصول للكتلة الصحيحة.
class TafsirRepository {
  TafsirData? _data;
  bool _isLoading = false;
  String? _error;

  bool get isLoaded => _data != null;
  bool get isLoading => _isLoading;
  String? get error => _error;

  Future<void> load() async {
    if (_data != null || _isLoading) return;
    _isLoading = true;
    _error = null;
    try {
      final jsonString = await rootBundle.loadString('assets/tafsir.json');
      final json = await compute(_parseJsonTafsir, jsonString) as Map<String, dynamic>;
      _data = TafsirData.fromJson(json);
    } catch (e) {
      _error = 'فشل تحميل بيانات التفسير: $e';
    } finally {
      _isLoading = false;
    }
  }

  /// كتلة التفسير لآية محددة (تحل التوجيه تلقائياً)، أو null.
  TafsirBlock? findBlock(int surah, int ayah) {
    final data = _data;
    if (data == null) return null;
    final key = '$surah:$ayah';
    // إما أن المفتاح نفسه كتلة، أو يوجَّه إلى كتلة
    final blockKey = data.redirects[key] ?? key;
    return data.blocks[blockKey];
  }

  /// نص التفسير لآية محددة (سلسلة فارغة إن لم يوجد).
  String findText(int surah, int ayah) {
    return findBlock(surah, ayah)?.text ?? '';
  }
}

// Top-level function for compute
Map<String, dynamic> _parseJsonTafsir(String text) {
  return jsonDecode(text) as Map<String, dynamic>;
}
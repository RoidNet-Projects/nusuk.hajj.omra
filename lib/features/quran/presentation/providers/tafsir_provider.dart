import 'package:flutter/foundation.dart';
import '../../data/repositories/tafsir_repository.dart';
import '../../domain/models/tafsir.dart';

/// يدير تفعيل/إلغاء ميزة التفسير وتحميل بياناتها.
class TafsirProvider with ChangeNotifier {
  final TafsirRepository _repository;

  bool _isEnabled = false;
  bool _isLoading = false;
  String? _error;

  TafsirProvider({required TafsirRepository repository})
      : _repository = repository;

  bool get isEnabled => _isEnabled;
  bool get isLoading => _isLoading;
  String? get error => _error;
  bool get isLoaded => _repository.isLoaded;

  /// تبديل التفعيل. عند التفعيل لأول مرة يحمّل البيانات.
  Future<void> toggle() async {
    _isEnabled = !_isEnabled;
    if (_isEnabled && !_repository.isLoaded) {
      await _loadData();
    }
    notifyListeners();
  }

  Future<void> _loadData() async {
    _isLoading = true;
    _error = null;
    notifyListeners();
    await _repository.load();
    _isLoading = false;
    _error = _repository.error;
    notifyListeners();
  }

  /// كتلة التفسير لآية معينة (فقط إن كانت الميزة مفعّلة)
  TafsirBlock? findBlock(int surah, int ayah) {
    if (!_isEnabled) return null;
    return _repository.findBlock(surah, ayah);
  }
}
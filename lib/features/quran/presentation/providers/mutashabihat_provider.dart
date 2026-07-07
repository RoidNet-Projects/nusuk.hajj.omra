import 'package:flutter/foundation.dart';
import '../../data/repositories/mutashabihat_repository.dart';
import '../../domain/models/mutashabihat.dart';

/// يدير تفعيل/إلغاء ميزة المتشابهات وتحميل بياناتها.
class MutashabihatProvider with ChangeNotifier {
  final MutashabihatRepository _repository;

  bool _isEnabled = false;
  bool _isLoading = false;
  String? _error;

  MutashabihatProvider({required MutashabihatRepository repository})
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

  /// الآيات المتشابهة لآية معينة (فقط إن كانت الميزة مفعّلة)
  List<SimilarAyah> findSimilar(int surah, int ayah) {
    if (!_isEnabled) return const [];
    return _repository.findSimilar(surah, ayah);
  }

  bool hasSimilar(int surah, int ayah) {
    if (!_isEnabled) return false;
    return _repository.hasSimilar(surah, ayah);
  }

  int similarCount(int surah, int ayah) {
    if (!_isEnabled) return 0;
    return _repository.similarCount(surah, ayah);
  }
}
import 'package:flutter/material.dart';
import '../../data/repositories/quran_repository.dart';
import '../../domain/models/surah.dart';
import '../../domain/models/quran_page.dart';

class QuranProvider extends ChangeNotifier {
  final QuranRepository _repository = QuranRepository();
  
  List<Surah> _surahs = [];
  bool _isLoading = false;
  String? _error;

  List<Surah> get surahs => _surahs;
  bool get isLoading => _isLoading;
  String? get error => _error;
  QuranRepository get repository => _repository;

  Future<void> initialize() async {
    if (_surahs.isNotEmpty) return;
    
    _isLoading = true;
    _error = null;
    notifyListeners();

    try {
      // Get surahs list
      _surahs = await _repository.getSurahsFromData();
      // Load page 1 to trigger loading assets/quran_pages.json and caching
      await _repository.getPage(1);
      _isLoading = false;
    } catch (e) {
      _isLoading = false;
      _error = e.toString();
    }
    notifyListeners();
  }

  QuranPage getPageSync(int pageNumber) {
    return _repository.getPageSync(pageNumber);
  }
}

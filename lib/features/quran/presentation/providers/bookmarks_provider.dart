import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class Bookmark {
  final int pageNumber;
  final String surahName;
  final DateTime addedAt;

  Bookmark({
    required this.pageNumber,
    required this.surahName,
    required this.addedAt,
  });

  Map<String, dynamic> toJson() => {
    'pageNumber': pageNumber,
    'surahName': surahName,
    'addedAt': addedAt.toIso8601String(),
  };

  factory Bookmark.fromJson(Map<String, dynamic> json) => Bookmark(
    pageNumber: json['pageNumber'] as int,
    surahName: json['surahName'] as String,
    addedAt: DateTime.parse(json['addedAt'] as String),
  );
}

class BookmarksProvider extends ChangeNotifier {
  List<Bookmark> _bookmarks = [];
  bool _initialized = false;

  List<Bookmark> get bookmarks => _bookmarks;
  bool get isInitialized => _initialized;

  BookmarksProvider() {
    loadBookmarks();
  }

  Future<void> loadBookmarks() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String? bookmarksJson = prefs.getString('quran_bookmarks');
      if (bookmarksJson != null) {
        final List<dynamic> decoded = json.decode(bookmarksJson);
        _bookmarks = decoded.map((item) => Bookmark.fromJson(item as Map<String, dynamic>)).toList();
        _bookmarks.sort((a, b) => b.addedAt.compareTo(a.addedAt));
      }
      _initialized = true;
      notifyListeners();
    } catch (e) {
      debugPrint('Error loading bookmarks: $e');
    }
  }

  Future<void> addBookmark(int pageNumber, String surahName) async {
    if (isBookmarked(pageNumber)) return;
    _bookmarks.add(Bookmark(
      pageNumber: pageNumber,
      surahName: surahName,
      addedAt: DateTime.now(),
    ));
    _bookmarks.sort((a, b) => b.addedAt.compareTo(a.addedAt));
    notifyListeners();
    await _saveToPrefs();
  }

  Future<void> removeBookmark(int pageNumber) async {
    _bookmarks.removeWhere((item) => item.pageNumber == pageNumber);
    notifyListeners();
    await _saveToPrefs();
  }

  Future<void> toggleBookmark(int pageNumber, String surahName) async {
    if (isBookmarked(pageNumber)) {
      await removeBookmark(pageNumber);
    } else {
      await addBookmark(pageNumber, surahName);
    }
  }

  bool isBookmarked(int pageNumber) {
    return _bookmarks.any((item) => item.pageNumber == pageNumber);
  }

  Future<void> _saveToPrefs() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      final String encoded = json.encode(_bookmarks.map((e) => e.toJson()).toList());
      await prefs.setString('quran_bookmarks', encoded);
    } catch (e) {
      debugPrint('Error saving bookmarks: $e');
    }
  }
}

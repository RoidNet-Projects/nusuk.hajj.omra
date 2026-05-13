import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final favoritesProvider = NotifierProvider<FavoritesNotifier, List<String>>(FavoritesNotifier.new);

class FavoritesNotifier extends Notifier<List<String>> {
  static const _key = 'favorite_articles';

  @override
  List<String> build() {
    _loadFavorites();
    return [];
  }

  Future<void> _loadFavorites() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getStringList(_key) ?? [];
  }

  Future<void> toggleFavorite(String articleId) async {
    final prefs = await SharedPreferences.getInstance();
    if (state.contains(articleId)) {
      state = state.where((id) => id != articleId).toList();
    } else {
      state = [...state, articleId];
    }
    await prefs.setStringList(_key, state);
  }

  bool isFavorite(String articleId) => state.contains(articleId);
}

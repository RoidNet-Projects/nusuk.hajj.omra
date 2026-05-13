import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final fontSizeProvider = NotifierProvider<FontSizeNotifier, double>(FontSizeNotifier.new);

class FontSizeNotifier extends Notifier<double> {
  static const _key = 'article_font_size';
  static const double _defaultSize = 18.0;

  @override
  double build() {
    _loadFontSize();
    return _defaultSize;
  }

  Future<void> _loadFontSize() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getDouble(_key) ?? _defaultSize;
  }

  Future<void> increase() async {
    if (state < 32) {
      state += 2;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_key, state);
    }
  }

  Future<void> decrease() async {
    if (state > 12) {
      state -= 2;
      final prefs = await SharedPreferences.getInstance();
      await prefs.setDouble(_key, state);
    }
  }

  Future<void> reset() async {
    state = _defaultSize;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setDouble(_key, state);
  }
}

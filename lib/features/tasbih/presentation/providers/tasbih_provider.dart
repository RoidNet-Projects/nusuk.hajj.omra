import 'package:flutter_riverpod/riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final tasbihProvider = StateNotifierProvider<TasbihNotifier, int>((ref) {
  return TasbihNotifier();
});

class TasbihNotifier extends StateNotifier<int> {
  TasbihNotifier() : super(0) {
    _loadCount();
  }

  static const _key = 'tasbih_count';

  Future<void> _loadCount() async {
    final prefs = await SharedPreferences.getInstance();
    state = prefs.getInt(_key) ?? 0;
  }

  Future<void> increment() async {
    state++;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, state);
  }

  Future<void> reset() async {
    state = 0;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_key, state);
  }
}

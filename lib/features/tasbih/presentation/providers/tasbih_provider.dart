import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

final tasbihProvider = NotifierProvider<TasbihNotifier, int>(TasbihNotifier.new);

class TasbihNotifier extends Notifier<int> {
  @override
  int build() {
    _loadCount();
    return 0;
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

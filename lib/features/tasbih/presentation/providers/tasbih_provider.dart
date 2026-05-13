import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class TasbihState {
  final int count;
  final bool isSoundEnabled;
  final bool isVibrationEnabled;
  final String currentTasbih;
  final int dailyGoal;
  final int dailyTotal;
  final String lastDate;

  TasbihState({
    required this.count,
    required this.isSoundEnabled,
    required this.isVibrationEnabled,
    required this.currentTasbih,
    required this.dailyGoal,
    required this.dailyTotal,
    required this.lastDate,
  });

  TasbihState copyWith({
    int? count,
    bool? isSoundEnabled,
    bool? isVibrationEnabled,
    String? currentTasbih,
    int? dailyGoal,
    int? dailyTotal,
    String? lastDate,
  }) {
    return TasbihState(
      count: count ?? this.count,
      isSoundEnabled: isSoundEnabled ?? this.isSoundEnabled,
      isVibrationEnabled: isVibrationEnabled ?? this.isVibrationEnabled,
      currentTasbih: currentTasbih ?? this.currentTasbih,
      dailyGoal: dailyGoal ?? this.dailyGoal,
      dailyTotal: dailyTotal ?? this.dailyTotal,
      lastDate: lastDate ?? this.lastDate,
    );
  }
}

final tasbihProvider = NotifierProvider<TasbihNotifier, TasbihState>(TasbihNotifier.new);

class TasbihNotifier extends Notifier<TasbihState> {
  static const _countKey = 'tasbih_count';
  static const _soundKey = 'tasbih_sound';
  static const _vibrationKey = 'tasbih_vibration';
  static const _tasbihKey = 'tasbih_text';
  static const _dailyGoalKey = 'tasbih_daily_goal';
  static const _dailyTotalKey = 'tasbih_daily_total';
  static const _lastDateKey = 'tasbih_last_date';

  @override
  TasbihState build() {
    _loadState();
    return TasbihState(
      count: 0,
      isSoundEnabled: true,
      isVibrationEnabled: true,
      currentTasbih: 'سبحان الله',
      dailyGoal: 1000,
      dailyTotal: 0,
      lastDate: '',
    );
  }

  Future<void> _loadState() async {
    final prefs = await SharedPreferences.getInstance();
    final today = DateTime.now().toIso8601String().split('T')[0];
    final savedDate = prefs.getString(_lastDateKey) ?? today;
    
    int savedDailyTotal = prefs.getInt(_dailyTotalKey) ?? 0;
    if (savedDate != today) {
      savedDailyTotal = 0;
      await prefs.setInt(_dailyTotalKey, 0);
      await prefs.setString(_lastDateKey, today);
    }

    state = state.copyWith(
      count: prefs.getInt(_countKey) ?? 0,
      isSoundEnabled: prefs.getBool(_soundKey) ?? true,
      isVibrationEnabled: prefs.getBool(_vibrationKey) ?? true,
      currentTasbih: prefs.getString(_tasbihKey) ?? 'سبحان الله',
      dailyGoal: prefs.getInt(_dailyGoalKey) ?? 1000,
      dailyTotal: savedDailyTotal,
      lastDate: today,
    );
  }

  Future<void> increment() async {
    final today = DateTime.now().toIso8601String().split('T')[0];
    final prefs = await SharedPreferences.getInstance();
    
    int newDailyTotal = state.dailyTotal;
    if (state.lastDate != today) {
      newDailyTotal = 1;
      await prefs.setString(_lastDateKey, today);
    } else {
      newDailyTotal++;
    }

    final newCount = state.count + 1;
    
    state = state.copyWith(
      count: newCount,
      dailyTotal: newDailyTotal,
      lastDate: today,
    );

    await prefs.setInt(_countKey, newCount);
    await prefs.setInt(_dailyTotalKey, newDailyTotal);
  }

  Future<void> reset() async {
    state = state.copyWith(count: 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_countKey, 0);
  }

  Future<void> toggleSound() async {
    state = state.copyWith(isSoundEnabled: !state.isSoundEnabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_soundKey, state.isSoundEnabled);
  }

  Future<void> toggleVibration() async {
    state = state.copyWith(isVibrationEnabled: !state.isVibrationEnabled);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_vibrationKey, state.isVibrationEnabled);
  }

  Future<void> setTasbih(String tasbih) async {
    state = state.copyWith(currentTasbih: tasbih, count: 0);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_tasbihKey, tasbih);
    await prefs.setInt(_countKey, 0);
  }

  Future<void> setDailyGoal(int goal) async {
    state = state.copyWith(dailyGoal: goal);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt(_dailyGoalKey, goal);
  }
}

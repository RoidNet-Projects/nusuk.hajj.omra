import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../../../core/theme/app_colors.dart';

/// Tawaf / Sa'i rounds counter (competitor strong feature, added
/// 2027-01-02): one huge tap area, count kept on the device even if
/// the app closes, vibration each round, undo and clear reset.
/// No ads here: it is used during the rite itself.
class RoundsCounterPage extends StatefulWidget {
  const RoundsCounterPage({super.key});

  @override
  State<RoundsCounterPage> createState() => _RoundsCounterPageState();
}

class _RoundsCounterPageState extends State<RoundsCounterPage> {
  static const _countKey = 'rounds_counter_count';
  static const _modeKey = 'rounds_counter_mode';
  int _count = 0;
  bool _isTawaf = true;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      if (!mounted) return;
      setState(() {
        _count = (prefs.getInt(_countKey) ?? 0).clamp(0, 7);
        _isTawaf = prefs.getBool(_modeKey) ?? true;
      });
    } catch (_) {
      // Counter still works for this session.
    }
  }

  Future<void> _save() async {
    try {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setInt(_countKey, _count);
      await prefs.setBool(_modeKey, _isTawaf);
    } catch (_) {}
  }

  void _tap() {
    if (_count >= 7) return;
    HapticFeedback.mediumImpact();
    setState(() => _count++);
    _save();
    if (_count == 7) HapticFeedback.heavyImpact();
  }

  void _undo() {
    if (_count == 0) return;
    setState(() => _count--);
    _save();
  }

  Future<void> _reset() async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('تصفير العداد؟'),
        content: const Text('سيبدأ العد من جديد.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(false),
            child: const Text('إلغاء'),
          ),
          TextButton(
            onPressed: () => Navigator.of(context).pop(true),
            child: const Text('تصفير'),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() => _count = 0);
      _save();
    }
  }

  @override
  Widget build(BuildContext context) {
    final done = _count >= 7;
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        title: const Text('عداد الطواف والسعي'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
      ),
      body: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            Row(
              children: [
                Expanded(child: _modeButton('الطواف', true)),
                const SizedBox(width: 12),
                Expanded(child: _modeButton('السعي', false)),
              ],
            ),
            const SizedBox(height: 20),
            Text(
              done
                  ? 'أتممت 7 أشواط، تقبل الله منك'
                  : 'الشوط $_count من 7',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 14),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 1; i <= 7; i++)
                  Container(
                    width: 34,
                    height: 34,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      color: i <= _count
                          ? AppColors.primary
                          : Colors.white,
                      border: Border.all(color: AppColors.primary, width: 2),
                    ),
                    alignment: Alignment.center,
                    child: Text(
                      '$i',
                      style: TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.bold,
                        color: i <= _count ? Colors.white : AppColors.primary,
                      ),
                    ),
                  ),
              ],
            ),
            const SizedBox(height: 24),
            Expanded(
              child: InkWell(
                onTap: _tap,
                borderRadius: BorderRadius.circular(28),
                child: Container(
                  width: double.infinity,
                  decoration: BoxDecoration(
                    gradient: AppColors.greenGradient,
                    borderRadius: BorderRadius.circular(28),
                    border: Border.all(color: AppColors.secondary, width: 2),
                  ),
                  alignment: Alignment.center,
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        '$_count',
                        style: const TextStyle(
                          fontSize: 110,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                      ),
                      const SizedBox(height: 8),
                      Text(
                        done
                            ? 'انتهى العد'
                            : 'اضغط هنا بعد كل شوط ${_isTawaf ? 'طواف' : 'سعي'}',
                        style: const TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.bold,
                          color: Colors.white,
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: OutlinedButton(
                    onPressed: _count == 0 ? null : _undo,
                    child: const Text('تراجع شوط', style: TextStyle(fontSize: 18)),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _count == 0 ? null : _reset,
                    child: const Text('تصفير العداد', style: TextStyle(fontSize: 18)),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            const Text(
              'يبقى العدد محفوظًا في هاتفك حتى لو أغلقت التطبيق.',
              style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }

  Widget _modeButton(String label, bool tawaf) {
    final selected = _isTawaf == tawaf;
    return ElevatedButton(
      onPressed: () {
        setState(() => _isTawaf = tawaf);
        _save();
      },
      style: ElevatedButton.styleFrom(
        backgroundColor: selected ? AppColors.primary : Colors.white,
        foregroundColor: selected ? Colors.white : AppColors.primary,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      ),
      child: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
    );
  }
}

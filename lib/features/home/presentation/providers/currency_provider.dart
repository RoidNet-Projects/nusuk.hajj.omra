import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:shared_preferences/shared_preferences.dart';

class CurrencyRate {
  final String code;
  final String name;
  final String flag;
  final double rate;

  CurrencyRate({
    required this.code,
    required this.name,
    required this.flag,
    required this.rate,
  });

  Map<String, dynamic> toJson() => {
    'code': code,
    'name': name,
    'flag': flag,
    'rate': rate,
  };

  factory CurrencyRate.fromJson(Map<String, dynamic> json) => CurrencyRate(
    code: json['code'],
    name: json['name'],
    flag: json['flag'],
    rate: (json['rate'] as num).toDouble(),
  );
}

final currencyRatesProvider = FutureProvider<List<CurrencyRate>>((ref) async {
  const cacheKey = 'cached_currency_rates';
  final prefs = await SharedPreferences.getInstance();
  
  try {
    final response = await http.get(Uri.parse('https://open.er-api.com/v6/latest/SAR')).timeout(const Duration(seconds: 5));
    
    if (response.statusCode == 200) {
      final data = json.decode(response.body);
      final rates = data['rates'] as Map<String, dynamic>;
      
      final targets = [
        {'code': 'USD', 'name': 'الدولار الأمريكي', 'flag': '🇺🇸'},
        {'code': 'EUR', 'name': 'اليورو', 'flag': '🇪🇺'},
        {'code': 'EGP', 'name': 'الجنية المصري', 'flag': '🇪🇬'},
        {'code': 'DZD', 'name': 'الدينار الجزائري', 'flag': '🇩🇿'},
        {'code': 'IQD', 'name': 'الدينار العراقي', 'flag': '🇮🇶'},
        {'code': 'MAD', 'name': 'الدرهم المغربي', 'flag': '🇲🇦'},
        {'code': 'JOD', 'name': 'الدينار الأردني', 'flag': '🇯🇴'},
        {'code': 'TND', 'name': 'الدينار التونسي', 'flag': '🇹🇳'},
        {'code': 'YER', 'name': 'الريال اليمني', 'flag': '🇾🇪'},
        {'code': 'LYD', 'name': 'الدينار الليبي', 'flag': '🇱🇾'},
        {'code': 'TRY', 'name': 'الليرة التركية', 'flag': '🇹🇷'},
        {'code': 'SYP', 'name': 'الليرة السورية', 'flag': '🇸🇾'},
        {'code': 'LBP', 'name': 'الليرة اللبنانية', 'flag': '🇱🇧'},
        {'code': 'AED', 'name': 'الدرهم الإماراتي', 'flag': '🇦🇪'},
        {'code': 'KWD', 'name': 'الدينار الكويتي', 'flag': '🇰🇼'},
        {'code': 'QAR', 'name': 'الريال القطري', 'flag': '🇶🇦'},
        {'code': 'OMR', 'name': 'الريال العماني', 'flag': '🇴🇲'},
        {'code': 'BHD', 'name': 'الدينار البحريني', 'flag': '🇧🇭'},
        {'code': 'SDG', 'name': 'الجنيه السوداني', 'flag': '🇸🇩'},
        {'code': 'MRU', 'name': 'الأوقية الموريتانية', 'flag': '🇲🇷'},
      ];

      final result = targets.map((t) {
        return CurrencyRate(
          code: t['code']!,
          name: t['name']!,
          flag: t['flag']!,
          rate: (rates[t['code']] as num).toDouble(),
        );
      }).toList();

      // Save to cache
      final jsonList = result.map((e) => e.toJson()).toList();
      await prefs.setString(cacheKey, json.encode(jsonList));
      
      return result;
    }
  } catch (e) {
    // Silently handle error and move to cache
  }

  // If we reach here, either fetch failed or returned non-200
  final cachedData = prefs.getString(cacheKey);
  if (cachedData != null) {
    final List<dynamic> decoded = json.decode(cachedData);
    return decoded.map((e) => CurrencyRate.fromJson(e)).toList();
  }

  throw Exception('تعذر جلب البيانات وليس هناك نسخة محفوظة');
});

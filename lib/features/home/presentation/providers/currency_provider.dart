import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:flutter_riverpod/flutter_riverpod.dart';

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
}

final currencyRatesProvider = FutureProvider<List<CurrencyRate>>((ref) async {
  final response = await http.get(Uri.parse('https://open.er-api.com/v6/latest/SAR'));
  
  if (response.statusCode == 200) {
    final data = json.decode(response.body);
    final rates = data['rates'] as Map<String, dynamic>;
    
    final targets = [
      {'code': 'EUR', 'name': 'اليورو', 'flag': '🇪🇺'},
      {'code': 'TRY', 'name': 'الليرة التركية', 'flag': '🇹🇷'},
      {'code': 'USD', 'name': 'الدولار الأمريكي', 'flag': '🇺🇸'},
      {'code': 'EGP', 'name': 'الجنية المصري', 'flag': '🇪🇬'},
      {'code': 'AED', 'name': 'الدرهم الإماراتي', 'flag': '🇦🇪'},
      {'code': 'KWD', 'name': 'الدينار الكويتي', 'flag': '🇰🇼'},
      {'code': 'SYP', 'name': 'الليرة السورية', 'flag': '🇸🇾'},
      {'code': 'DZD', 'name': 'الدينار الجزائري', 'flag': '🇩🇿'},
      {'code': 'MAD', 'name': 'الدرهم المغربي', 'flag': '🇲🇦'},
      {'code': 'QAR', 'name': 'الريال القطري', 'flag': '🇶🇦'},
      {'code': 'JOD', 'name': 'الدينار الأردني', 'flag': '🇯🇴'},
      {'code': 'OMR', 'name': 'الريال العماني', 'flag': '🇴🇲'},
      {'code': 'BHD', 'name': 'الدينار البحريني', 'flag': '🇧🇭'},
    ];

    return targets.map((t) {
      return CurrencyRate(
        code: t['code']!,
        name: t['name']!,
        flag: t['flag']!,
        rate: (rates[t['code']] as num).toDouble(),
      );
    }).toList();
  } else {
    throw Exception('Failed to load currency rates');
  }
});

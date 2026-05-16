import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import '../../../../core/config/app_config.dart';

final sliderProvider = FutureProvider<List<SliderItem>>((ref) async {
  try {
    debugPrint('SliderProvider: Fetching from ${AppConfig.sliderUrl}');
    final response = await http.get(
      Uri.parse(AppConfig.sliderUrl),
      headers: {
        'User-Agent': 'Mozilla/5.0 (Windows NT 10.0; Win64; x64) AppleWebKit/537.36 (KHTML, like Gecko) Chrome/91.0.4472.124 Safari/537.36',
        'Accept': 'application/json',
      },
    ).timeout(const Duration(seconds: 10));
    
    debugPrint('SliderProvider: Response status=${response.statusCode}');
    
    if (response.statusCode == 200) {
      final String body = response.body.trim();
      final List<dynamic> data = json.decode(body);
      return data.map((item) => SliderItem.fromJson(item)).toList();
    } else {
      final error = 'Failed to load slider data: Status ${response.statusCode}';
      debugPrint(error);
      FirebaseCrashlytics.instance.log(error);
      throw Exception(error);
    }
  } catch (e, stack) {
    debugPrint('SliderProvider error: $e');
    FirebaseCrashlytics.instance.recordError(e, stack, reason: 'Slider data fetch failed');
    rethrow;
  }
});

class SliderItem {
  final String imageUrl;
  final String link;
  final String linkType;

  SliderItem({required this.imageUrl, required this.link, required this.linkType});

  factory SliderItem.fromJson(Map<String, dynamic> json) {
    return SliderItem(
      imageUrl: '${AppConfig.sliderImagesBaseUrl}${json['filename_ar']}',
      link: json['link'],
      linkType: json['linkType'],
    );
  }
}

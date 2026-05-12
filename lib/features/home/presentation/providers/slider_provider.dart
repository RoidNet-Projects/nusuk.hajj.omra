import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;
import '../../../../core/config/app_config.dart';

final sliderProvider = FutureProvider<List<SliderItem>>((ref) async {
  final response = await http.get(Uri.parse(AppConfig.sliderUrl));
  if (response.statusCode == 200) {
    final List<dynamic> data = json.decode(response.body);
    return data.map((item) => SliderItem.fromJson(item)).toList();
  } else {
    throw Exception('Failed to load slider data');
  }
});

class SliderItem {
  final String imageUrl;
  final String link;
  final String linkType;

  SliderItem({required this.imageUrl, required this.link, required this.linkType});

  factory SliderItem.fromJson(Map<String, dynamic> json) {
    const baseUrl = 'https://pub-734d92d96b2342e99dba0e08e37c94a5.r2.dev/wallpapers/ads/';
    return SliderItem(
      imageUrl: '$baseUrl${json['filename_ar']}',
      link: json['link'],
      linkType: json['linkType'],
    );
  }
}

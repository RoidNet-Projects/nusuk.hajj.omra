import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

String read(String p) => File(p).readAsStringSync();

void main() {
  test('rounds counter wired, persisted, no ads on rite page', () {
    final page = read(
        'lib/features/counter/presentation/pages/rounds_counter_page.dart');
    expect(page, contains('عداد الطواف والسعي'));
    expect(page, contains('اضغط هنا بعد كل شوط'));
    expect(page, contains('rounds_counter_count'));
    expect(page, isNot(contains('AdService')));
    expect(page, isNot(contains('BannerAd')));
    expect(read('lib/core/config/app_routes.dart'),
        contains("roundsCounter = '/rounds-counter'"));
    expect(
        read('lib/features/home/presentation/widgets/quick_services.dart'),
        contains('عداد الطواف والسعي'));
  });

  test('cold start: nothing blocks first frame', () {
    final main = read('lib/main.dart');
    expect(main.indexOf('runApp('),
        lessThan(main.indexOf('Firebase.initializeApp')));
    expect(main, contains('addPostFrameCallback'));
    final slider =
        read('lib/features/home/presentation/providers/slider_provider.dart');
    expect(slider, contains('Duration(seconds: 3)'));
  });
}

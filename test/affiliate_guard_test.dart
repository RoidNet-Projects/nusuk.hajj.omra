import 'package:flutter_test/flutter_test.dart';
import 'package:nusuk_hajj_omra/features/home/domain/models/affiliate_offer.dart';

void main() {
  test('inactive Hotellook hotel affiliate card stays removed', () {
    final titles = AffiliateOffer.allOffers.map((o) => o.title).toList();
    final links =
        AffiliateOffer.allOffers.map((o) => o.linkUrl ?? '').join(' ');
    expect(titles, isNot(contains('حجوزات الفنادق')));
    expect(links, isNot(contains('SYHbWWC9')));
    expect(links.toLowerCase(), isNot(contains('hotellook')));
    expect(titles, contains('حجوزات الطيران'));
    expect(titles, contains('تخزين الشنط'));
    expect(links, contains('https://radicalstorage.tpx.lt/72YhRUxI'));
  });
}

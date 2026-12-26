import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nusuk_hajj_omra/features/quran/domain/models/quran_page.dart';
import 'package:nusuk_hajj_omra/features/quran/presentation/utils/ayah_marker.dart';
import 'package:nusuk_hajj_omra/features/quran/presentation/utils/surah_title.dart';
import 'package:nusuk_hajj_omra/features/quran/presentation/widgets/mushaf_surah_header.dart';

/// Guards for the approved quran.ws Hafs asset ported from hifz:
/// 604 pages, 6236 ayahs, 112 basmalah openings, and no embedded
/// end-of-ayah marker (U+06DD) in the data (marker is display-only).
void main() {
  group('approved Hafs asset', () {
    final raw = File('assets/quran_pages.json').readAsStringSync();
    final pages = jsonDecode(raw) as Map<String, dynamic>;
    final verses = <Map<String, dynamic>>[
      for (final page in pages.values)
        for (final v in (page as Map<String, dynamic>)['verses'] as List)
          v as Map<String, dynamic>,
    ];

    test('604 pages numbered 1..604', () {
      expect(pages.length, 604);
      for (var i = 1; i <= 604; i++) {
        expect(pages.containsKey('$i'), isTrue, reason: 'page $i');
      }
    });

    test('6236 ayahs, each surah:ayah once', () {
      expect(verses.length, 6236);
      final seen = verses.map((v) => '${v['surah']}:${v['ayah']}').toSet();
      expect(seen.length, 6236);
    });

    test('112 basmalah openings; none for Al-Fatihah and At-Tawbah', () {
      final withBasmalah =
          verses.where((v) => (v['basmalah'] as String?)?.isNotEmpty ?? false);
      expect(withBasmalah.length, 112);
      final openings = verses.where((v) => v['isFirstAyah'] == true);
      expect(openings.length, 114);
      final without = openings
          .where((v) => (v['basmalah'] as String?)?.isNotEmpty != true)
          .map((v) => v['surah'])
          .toList();
      expect(without, [1, 9]);
    });

    test('no embedded U+06DD marker anywhere in the data', () {
      expect(raw.contains('\u06DD'), isFalse);
      for (final v in verses) {
        expect((v['text'] as String).contains('\u06DD'), isFalse);
      }
    });

    test('model parses the basmalah field', () {
      final baqarahFirst = verses.firstWhere(
          (v) => v['surah'] == 2 && v['ayah'] == 1);
      final verse = QuranVerse.fromJson(baqarahFirst, totalVerses: 286);
      expect(verse.basmalah, isNotNull);
      expect(verse.basmalah, isNotEmpty);
      expect(verse.text.contains('\u06DD'), isFalse);
    });
  });

  group('display-time ayah marker', () {
    test('builds U+06DD with Arabic-Indic digits', () {
      expect(ayahMarker(1), '\u06DD\u0661');
      expect(ayahMarker(10), '\u06DD\u0661\u0660');
      expect(ayahMarker(255), '\u06DD\u0662\u0665\u0665');
      expect(ayahMarker(286), '\u06DD\u0662\u0668\u0666');
    });

    test('marker matches the tap-target regex', () {
      final marker = ayahMarker(2);
      expect(verseEndRegex.hasMatch('text$marker'), isTrue);
      expect(verseEndRegex.hasMatch('text'), isFalse);
    });
  });

  group('surah header', () {
    test('surahTitle strips the word surah', () {
      expect(surahTitle('سورة الملك'), 'الملك');
      expect(surahTitle('المُلك'), 'المُلك');
      expect(surahTitle('  سورة آل عمران '), 'آل عمران');
    });

    testWidgets('bare centered name, Latin-digit badges, gold border',
        (tester) async {
      tester.view.physicalSize = const Size(360, 200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: MushafSurahHeader(
                name: 'سورة الملك',
                verseCount: 30,
                surahNumber: 67,
                fontSize: 24,
              ),
            ),
          ),
        ),
      );
      expect(find.text('الملك'), findsOneWidget);
      expect(find.text('سورة الملك'), findsNothing);
      expect(find.text('رقمها'), findsOneWidget);
      expect(find.text('آياتها'), findsOneWidget);
      expect(find.text('67'), findsOneWidget);
      expect(find.text('30'), findsOneWidget);
      // No Arabic-Indic digits in the badges.
      for (final e in find.byType(Text).evaluate()) {
        final data = (e.widget as Text).data ?? '';
        expect(RegExp(r'[\u0660-\u0669]').hasMatch(data), isFalse,
            reason: data);
      }
      // Name shrinks, never crops.
      expect(find.byType(FittedBox), findsOneWidget);
      final fitted = tester.widget<FittedBox>(find.byType(FittedBox));
      expect(fitted.fit, BoxFit.scaleDown);
      // Gold border on the header container.
      final container = tester.widget<Container>(
          find.ancestor(of: find.text('الملك'), matching: find.byType(Container)).first);
      final decoration = container.decoration as BoxDecoration;
      expect(decoration.border!.top.color, const Color(0xFFC9A227));
      expect(tester.takeException(), isNull);
    });

    testWidgets('long name at 360 width does not overflow', (tester) async {
      tester.view.physicalSize = const Size(360, 200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: Directionality(
              textDirection: TextDirection.rtl,
              child: MushafSurahHeader(
                name: 'سورة آل عمران',
                verseCount: 200,
                surahNumber: 3,
                fontSize: 28,
              ),
            ),
          ),
        ),
      );
      expect(find.text('آل عمران'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });
  });
}

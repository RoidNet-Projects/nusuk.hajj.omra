import 'package:quran/quran.dart' as quran;
import '../../domain/models/surah.dart';
import '../../domain/models/surah_detail.dart';

class QuranRepository {
  Future<List<Surah>> getSurahs() async {
    return List.generate(114, (index) {
      final id = index + 1;
      return Surah(
        id: id,
        name: quran.getSurahNameArabic(id),
        transliteration: quran.getSurahName(id),
        translation: quran.getSurahNameEnglish(id),
        type: quran.getPlaceOfRevelation(id) == 'Makkah' ? 'meccan' : 'medinan',
        totalVerses: quran.getVerseCount(id),
      );
    });
  }

  Future<SurahDetail> getSurahDetail(int surahNumber) async {
    final versesCount = quran.getVerseCount(surahNumber);
    final verses = List.generate(versesCount, (index) {
      final ayahNumber = index + 1;
      return Ayah(
        id: ayahNumber,
        text: quran.getVerse(surahNumber, ayahNumber, verseEndSymbol: true),
        // The package provides translations. Default is Saheeh International.
        translation: quran.getVerseTranslation(surahNumber, ayahNumber),
        transliteration: '',
      );
    });

    return SurahDetail(
      id: surahNumber,
      name: quran.getSurahNameArabic(surahNumber),
      transliteration: quran.getSurahName(surahNumber),
      translation: quran.getSurahNameEnglish(surahNumber),
      type: quran.getPlaceOfRevelation(surahNumber) == 'Makkah' ? 'meccan' : 'medinan',
      totalVerses: versesCount,
      verses: verses,
    );
  }
}

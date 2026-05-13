class QuranPage {
  final int pageNumber;
  final List<QuranVerse> verses;

  QuranPage({
    required this.pageNumber,
    required this.verses,
  });

  factory QuranPage.fromJson(int pageNumber, Map<String, dynamic> json) {
    return QuranPage(
      pageNumber: pageNumber,
      verses: (json['verses'] as List)
          .map((v) => QuranVerse.fromJson(v as Map<String, dynamic>))
          .toList(),
    );
  }
}

class QuranVerse {
  final int surah;
  final int ayah;
  final String text;
  final String surahName;
  final bool isFirstAyah;
  final int? totalVerses;

  QuranVerse({
    required this.surah,
    required this.ayah,
    required this.text,
    required this.surahName,
    required this.isFirstAyah,
    this.totalVerses,
  });

  factory QuranVerse.fromJson(Map<String, dynamic> json, {int? totalVerses}) {
    return QuranVerse(
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
      text: json['text'] as String,
      surahName: json['surahName'] as String,
      isFirstAyah: json['isFirstAyah'] as bool,
      totalVerses: totalVerses,
    );
  }
}

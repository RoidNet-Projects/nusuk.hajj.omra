class SurahDetail {
  final int id;
  final String name;
  final String transliteration;
  final String translation;
  final String type;
  final int totalVerses;
  final List<Ayah> verses;

  SurahDetail({
    required this.id,
    required this.name,
    required this.transliteration,
    required this.translation,
    required this.type,
    required this.totalVerses,
    required this.verses,
  });

  factory SurahDetail.fromJson(Map<String, dynamic> json) {
    return SurahDetail(
      id: json['id'] as int,
      name: json['name'] as String,
      transliteration: json['transliteration'] as String,
      translation: json['translation'] as String,
      type: json['type'] as String,
      totalVerses: json['total_verses'] as int,
      verses: (json['verses'] as List)
          .map((i) => Ayah.fromJson(i as Map<String, dynamic>))
          .toList(),
    );
  }
}

class Ayah {
  final int id;
  final String text;
  final String translation;
  final String transliteration;

  Ayah({
    required this.id,
    required this.text,
    required this.translation,
    required this.transliteration,
  });

  factory Ayah.fromJson(Map<String, dynamic> json) {
    return Ayah(
      id: json['id'] as int,
      text: json['text'] as String,
      translation: json['translation'] as String,
      transliteration: json['transliteration'] as String,
    );
  }
}

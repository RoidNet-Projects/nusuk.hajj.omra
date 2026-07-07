import 'package:equatable/equatable.dart';

/// بيانات المتشابهات - مصدرها Tarteel QUL "Similar Ayahs" (MIT License)
/// البنية: كل مدخل = آية مصدر + قائمة آيات متشابهة لها (مع نصها ودرجة تطابقها)

class MutashabihatData extends Equatable {
  final List<MutashabihatEntry> entries;
  final MutashabihatMetadata metadata;

  const MutashabihatData({
    required this.entries,
    required this.metadata,
  });

  factory MutashabihatData.fromJson(Map<String, dynamic> json) {
    return MutashabihatData(
      entries: (json['mutashabihat'] as List)
          .map((e) => MutashabihatEntry.fromJson(e as Map<String, dynamic>))
          .toList(),
      metadata: MutashabihatMetadata.fromJson(
          json['metadata'] as Map<String, dynamic>),
    );
  }

  @override
  List<Object?> get props => [entries, metadata];
}

class MutashabihatEntry extends Equatable {
  final int surah;
  final int ayah;
  final String name;
  final String text;
  final List<SimilarAyah> similar;

  const MutashabihatEntry({
    required this.surah,
    required this.ayah,
    required this.name,
    required this.text,
    required this.similar,
  });

  factory MutashabihatEntry.fromJson(Map<String, dynamic> json) {
    return MutashabihatEntry(
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
      name: json['name'] as String,
      text: json['text'] as String,
      similar: (json['similar'] as List)
          .map((s) => SimilarAyah.fromJson(s as Map<String, dynamic>))
          .toList(),
    );
  }

  @override
  List<Object?> get props => [surah, ayah, name, text, similar];
}

class SimilarAyah extends Equatable {
  final int surah;
  final int ayah;
  final String name;
  final String text;
  final int score;

  const SimilarAyah({
    required this.surah,
    required this.ayah,
    required this.name,
    required this.text,
    required this.score,
  });

  factory SimilarAyah.fromJson(Map<String, dynamic> json) {
    return SimilarAyah(
      surah: json['surah'] as int,
      ayah: json['ayah'] as int,
      name: json['name'] as String,
      text: json['text'] as String,
      score: json['score'] as int,
    );
  }

  @override
  List<Object?> get props => [surah, ayah, name, text, score];
}

class MutashabihatMetadata extends Equatable {
  final String source;
  final String license;
  final String version;
  final int count;

  const MutashabihatMetadata({
    required this.source,
    required this.license,
    required this.version,
    required this.count,
  });

  factory MutashabihatMetadata.fromJson(Map<String, dynamic> json) {
    return MutashabihatMetadata(
      source: json['source'] as String,
      license: json['license'] as String,
      version: json['version'] as String,
      count: json['count'] as int,
    );
  }

  @override
  List<Object?> get props => [source, license, version, count];
}
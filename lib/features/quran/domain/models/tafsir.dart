import 'package:equatable/equatable.dart';

/// نموذج تفسير السعدي.
/// البنية: كل آية تشير (مباشرة أو عبر توجيه) إلى كتلة تفسير فريدة.
/// بعض الكتل تغطي عدة آيات متتالية (السعدي يدمجها)، لذلك نخزن:
///   - blocks: المفاتيح الفريدة (1738) مع نصها والآيات التي تغطيها
///   - redirects: توجيه كل آية إلى كتلتها (4498)

class TafsirData extends Equatable {
  final Map<String, TafsirBlock> blocks;
  final Map<String, String> redirects;
  final TafsirMetadata metadata;

  const TafsirData({
    required this.blocks,
    required this.redirects,
    required this.metadata,
  });

  factory TafsirData.fromJson(Map<String, dynamic> json) {
    final blocksRaw = json['blocks'] as Map<String, dynamic>;
    final redirectsRaw = json['redirects'] as Map<String, dynamic>;
    return TafsirData(
      blocks: blocksRaw.map((k, v) =>
          MapEntry(k, TafsirBlock.fromJson(v as Map<String, dynamic>))),
      redirects: redirectsRaw.map((k, v) => MapEntry(k, v as String)),
      metadata: TafsirMetadata.fromJson(
          json['metadata'] as Map<String, dynamic>),
    );
  }

  @override
  List<Object?> get props => [blocks, redirects, metadata];
}

class TafsirBlock extends Equatable {
  final String text;
  final List<String> ayahKeys;

  const TafsirBlock({required this.text, required this.ayahKeys});

  factory TafsirBlock.fromJson(Map<String, dynamic> json) {
    return TafsirBlock(
      text: json['text'] as String,
      ayahKeys: (json['ayah_keys'] as List)
          .map((e) => e as String)
          .toList(),
    );
  }

  @override
  List<Object?> get props => [text, ayahKeys];
}

class TafsirMetadata extends Equatable {
  final String source;
  final String license;
  final String version;
  final int totalAyahs;
  final int uniqueBlocks;

  const TafsirMetadata({
    required this.source,
    required this.license,
    required this.version,
    required this.totalAyahs,
    required this.uniqueBlocks,
  });

  factory TafsirMetadata.fromJson(Map<String, dynamic> json) {
    return TafsirMetadata(
      source: json['source'] as String,
      license: json['license'] as String,
      version: json['version'] as String,
      totalAyahs: json['total_ayahs'] as int,
      uniqueBlocks: json['unique_blocks'] as int,
    );
  }

  @override
  List<Object?> get props => [source, license, version, totalAyahs, uniqueBlocks];
}
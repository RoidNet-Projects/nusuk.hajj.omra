/// يفصلّ نص كتلة تفسير السعدي إلى مقاطع مستقلة باستخدام علامات `{N}` المدمجة.
///
/// أنماط العلامات التي يتعامل معها:
///   - `{6}`   → مقطع لآية مفردة (قابل للتمييز عند الضغط)
///   - `{165 ـ 167}` → مقطع لنطاق آيات (شارة موحدة)
///   - نص قبل أول علامة → مقدمة (نوع الكتابة: مكية/مدنية...)
class TafsirSegment {
  final TafsirSegType type;
  final int? ayahNumber;
  final String? rangeLabel;
  final String text;

  const TafsirSegment({
    required this.type,
    required this.text,
    this.ayahNumber,
    this.rangeLabel,
  });
}

enum TafsirSegType { preamble, ayah, range, plain }

/// يحوّل كتلة تفسير إلى قائمة مقاطع مرتّبة كما تظهر في النص.
List<TafsirSegment> parseTafsirBlock(String text) {
  // نمط موحّد يمسك {N} و {N ـ M} و {N ـ M ـ K}
  final re = RegExp(r'\{(\d+(?:\s*[ـ\-]\s*\d+)*)\}');
  final matches = re.allMatches(text).toList();

  if (matches.isEmpty) {
    final t = text.trim();
    return t.isEmpty
        ? const []
        : [TafsirSegment(type: TafsirSegType.plain, text: t)];
  }

  final segs = <TafsirSegment>[];

  // مقدمة: النص قبل أول علامة
  if (matches.first.start > 0) {
    final p = text.substring(0, matches.first.start).trim();
    if (p.isNotEmpty) {
      segs.add(TafsirSegment(type: TafsirSegType.preamble, text: p));
    }
  }

  // كل علامة تفتح مقطعاً يمتد حتى العلامة التالية
  for (var i = 0; i < matches.length; i++) {
    final m = matches[i];
    final raw = m.group(1)!;
    final contentStart = m.end;
    final contentEnd =
        i + 1 < matches.length ? matches[i + 1].start : text.length;
    final content = text.substring(contentStart, contentEnd).trim();

    if (RegExp(r'[ـ\-]').hasMatch(raw)) {
      segs.add(TafsirSegment(
        type: TafsirSegType.range,
        rangeLabel: _normalizeRange(raw),
        text: content,
      ));
    } else {
      segs.add(TafsirSegment(
        type: TafsirSegType.ayah,
        ayahNumber: int.parse(raw),
        text: content,
      ));
    }
  }
  return segs;
}

/// يحوّل "١٦٥ ـ ١٦٦ ـ ١٦٧" إلى "١٦٥-١٦٧" (أول رقم ـ آخر رقم)
String _normalizeRange(String raw) {
  final nums = RegExp(r'\d+').allMatches(raw).map((m) => m.group(0)!).toList();
  if (nums.length < 2) return raw.trim();
  return '${nums.first}-${nums.last}';
}

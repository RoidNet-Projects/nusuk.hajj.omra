import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdf/pdf.dart';
import 'package:pdf/widgets.dart' as pw;
import 'package:share_plus/share_plus.dart';

import '../../../../core/theme/app_colors.dart';
import '../../data/personal_guide.dart';

/// "My complete file": the huge personalized guide, readable in the
/// app chapter by chapter, searchable, and savable/shareable as a
/// personal PDF in the traveller's name. PDF pages are rendered from
/// the same Arabic widgets the user reads, so the Arabic shaping in
/// the file is exactly what he sees on screen.
class PersonalFileSection extends StatefulWidget {
  const PersonalFileSection({
    super.key,
    required this.profile,
    required this.locked,
    required this.onLockedTap,
  });

  final PersonalGuideProfile profile;

  /// True in the free demo: readable sample, no PDF, no sharing.
  final bool locked;
  final VoidCallback onLockedTap;

  @override
  State<PersonalFileSection> createState() => _PersonalFileSectionState();
}

class _PersonalFileSectionState extends State<PersonalFileSection> {
  final _search = TextEditingController();
  String _query = '';
  bool _makingPdf = false;
  String _pdfProgress = '';

  List<GuideChapter> get _chapters => buildPersonalGuide(widget.profile);

  @override
  void dispose() {
    _search.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final chapters = _chapters;
    final totalItems = guideItemCount(chapters);
    final query = _query.trim();
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _cover(chapters.length, totalItems),
        const SizedBox(height: 16),
        TextField(
          controller: _search,
          onChanged: (v) => setState(() => _query = v),
          style: const TextStyle(fontSize: 18),
          decoration: InputDecoration(
            hintText: 'ابحث في ملفك: طواف، دواء، ضياع، روضة...',
            hintStyle: const TextStyle(fontSize: 17),
            prefixIcon: const Icon(Icons.search_rounded, size: 28),
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
            filled: true,
            fillColor: Colors.white,
          ),
        ),
        const SizedBox(height: 14),
        ElevatedButton.icon(
          onPressed: _makingPdf
              ? null
              : widget.locked
                  ? widget.onLockedTap
                  : () => _makePdf(chapters),
          icon: Icon(widget.locked ? Icons.lock_rounded : Icons.picture_as_pdf_rounded, size: 28),
          label: Text(_makingPdf ? _pdfProgress : 'احفظ ملفي كاملا PDF وشاركه'),
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: Colors.white,
            minimumSize: const Size.fromHeight(68),
            textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          ),
        ),
        const SizedBox(height: 8),
        const Text(
          'ملف واحد باسمك فيه كل فصول رحلتك، تحفظه في هاتفك أو ترسله لأهلك ومرافقك، ويعمل بلا إنترنت.',
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, height: 1.5, color: AppColors.textSecondary),
        ),
        const SizedBox(height: 18),
        const Text('فصول ملفك', style: TextStyle(fontSize: 25, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        for (var i = 0; i < chapters.length; i++)
          if (query.isEmpty || _chapterMatches(chapters[i], query))
            _chapterCard(i, chapters[i], query),
      ],
    );
  }

  bool _chapterMatches(GuideChapter c, String query) =>
      c.title.contains(query) ||
      c.intro.contains(query) ||
      c.items.any((item) => item.contains(query));

  Widget _cover(int chapterCount, int itemCount) {
    final p = widget.profile;
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset('assets/premium/hero_makkah.webp', height: 190, fit: BoxFit.cover),
          Container(
            color: const Color(0xFF063B2A),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              children: [
                Text(
                  'ملف ${p.journeyYours} الكامل',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 28, fontWeight: FontWeight.bold, height: 1.4),
                ),
                const SizedBox(height: 6),
                Text(
                  p.displayName,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Color(0xFFF3D27A), fontSize: 24, fontWeight: FontWeight.bold, height: 1.4),
                ),
                const SizedBox(height: 8),
                Text(
                  '$chapterCount فصلا و$itemCount خطوة مفصلة، من قبل السفر بشهر إلى العودة إلى البيت، '
                  'مكتوبة على أيامك وفندقك ومرافقك وإيقاعك.',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 18, height: 1.6),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _chapterCard(int index, GuideChapter chapter, String query) {
    final items = query.isEmpty
        ? chapter.items
        : chapter.items.where((item) => item.contains(query)).toList();
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: ExpansionTile(
        initiallyExpanded: query.isNotEmpty || index == 0,
        leading: CircleAvatar(
          backgroundColor: AppColors.primary,
          child: Text('${index + 1}', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
        ),
        title: Text(chapter.title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.4)),
        subtitle: Text('${chapter.items.length} خطوة مفصلة', style: const TextStyle(fontSize: 15)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: [
          Text(chapter.intro, style: const TextStyle(fontSize: 17, height: 1.6, color: AppColors.textSecondary)),
          const SizedBox(height: 12),
          for (var i = 0; i < items.length; i++)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Container(
                    width: 34,
                    height: 34,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: AppColors.primary.withValues(alpha: 0.12),
                      shape: BoxShape.circle,
                    ),
                    child: Text('${i + 1}', style: const TextStyle(fontSize: 15, fontWeight: FontWeight.bold, color: AppColors.primary)),
                  ),
                  const SizedBox(width: 10),
                  Expanded(child: Text(items[i], style: const TextStyle(fontSize: 18, height: 1.65))),
                ],
              ),
            ),
        ],
      ),
    );
  }

  // ---------- Personal PDF from the same Arabic widgets ----------

  List<Widget> _pdfPages(List<GuideChapter> chapters) {
    final p = widget.profile;
    final pages = <Widget>[];
    pages.add(_pdfPage(
      title: 'ملف ${p.journeyYours} الكامل',
      subtitle: p.displayName,
      body: [
        '${chapters.length} فصلا و${guideItemCount(chapters)} خطوة مفصلة',
        '${p.makkahDays} أيام في مكة المكرمة و${p.madinahDays} أيام في المدينة المنورة',
        'تاريخ البدء: ${p.startDateText}',
        if (p.hotel.trim().isNotEmpty) 'الفندق: ${p.hotel.trim()}',
        if (p.companion.trim().isNotEmpty)
          'المرافق: ${p.companion.trim()} ${p.companionPhone.trim()}',
        'هذا الملف مكتوب لك أنت، على أيامك وإيقاعك وحالتك. '
            'اقرأ فصلا واحدا في وقته، واتبع تعليمات حملتك والجهات الرسمية أولا دائما.',
        'تقبل الله منك، وجعل رحلتك مباركة آمنة.',
      ],
      pageNumber: 1,
    ));
    var pageNumber = 1;
    for (final chapter in chapters) {
      // 7 detailed steps per page keeps the print large and readable.
      for (var start = 0; start < chapter.items.length; start += 7) {
        pageNumber++;
        final slice = chapter.items.skip(start).take(7).toList();
        pages.add(_pdfPage(
          title: chapter.title,
          subtitle: start == 0 ? chapter.intro : 'تابع: ${chapter.title}',
          body: [
            for (var i = 0; i < slice.length; i++) '${start + i + 1}. ${slice[i]}',
          ],
          pageNumber: pageNumber,
        ));
      }
    }
    return pages;
  }

  Widget _pdfPage({
    required String title,
    required String subtitle,
    required List<String> body,
    required int pageNumber,
  }) {
    return Container(
      width: 794,
      height: 1123,
      color: Colors.white,
      padding: const EdgeInsets.fromLTRB(56, 48, 56, 40),
      child: Directionality(
        textDirection: TextDirection.rtl,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 16),
              decoration: BoxDecoration(
                color: const Color(0xFF063B2A),
                borderRadius: BorderRadius.circular(16),
              ),
              child: Column(
                children: [
                  Text(title,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Colors.white, fontSize: 30, fontWeight: FontWeight.bold, height: 1.4, fontFamily: 'Almarai')),
                  const SizedBox(height: 6),
                  Text(subtitle,
                      textAlign: TextAlign.center,
                      style: const TextStyle(color: Color(0xFFF3D27A), fontSize: 20, height: 1.5, fontFamily: 'Almarai')),
                ],
              ),
            ),
            const SizedBox(height: 28),
            for (final line in body)
              Padding(
                padding: const EdgeInsets.only(bottom: 20),
                child: Text(line,
                    style: const TextStyle(fontSize: 23, height: 1.7, color: Color(0xFF16352A), fontFamily: 'Almarai')),
              ),
            const Spacer(),
            Text('ملف ${widget.profile.journeyYours} - ${widget.profile.displayName} - صفحة $pageNumber',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 16, color: AppColors.textSecondary, fontFamily: 'Almarai')),
          ],
        ),
      ),
    );
  }

  Future<void> _makePdf(List<GuideChapter> chapters) async {
    if (_makingPdf) return;
    setState(() {
      _makingPdf = true;
      _pdfProgress = 'جار تجهيز ملفك...';
    });
    final keys = <GlobalKey>[];
    final pages = _pdfPages(chapters);
    final overlay = Overlay.of(context);
    late OverlayEntry entry;
    entry = OverlayEntry(
      builder: (_) => Positioned(
        left: -2000,
        top: 0,
        child: Material(
          child: Column(
            children: [
              for (var i = 0; i < pages.length; i++)
                RepaintBoundary(key: keys[i], child: pages[i]),
            ],
          ),
        ),
      ),
    );
    for (var i = 0; i < pages.length; i++) {
      keys.add(GlobalKey());
    }
    overlay.insert(entry);
    try {
      // Let every page lay out and paint before capturing it.
      await Future<void>.delayed(const Duration(milliseconds: 600));
      final doc = pw.Document(
        title: 'ملف ${widget.profile.journeyYours} الكامل - ${widget.profile.displayName}',
        author: 'Nusuk',
      );
      for (var i = 0; i < keys.length; i++) {
        if (mounted) {
          setState(() => _pdfProgress = 'جار تجهيز ملفك: صفحة ${i + 1} من ${keys.length}');
        }
        final boundary =
            keys[i].currentContext!.findRenderObject()! as RenderRepaintBoundary;
        final image = await boundary.toImage(pixelRatio: 1.6);
        final byteData = await image.toByteData(format: ui.ImageByteFormat.png);
        final bytes = byteData!.buffer.asUint8List();
        doc.addPage(
          pw.Page(
            pageFormat: PdfPageFormat.a4,
            margin: pw.EdgeInsets.zero,
            build: (_) => pw.Image(pw.MemoryImage(bytes), fit: pw.BoxFit.cover),
          ),
        );
      }
      final pdfBytes = await doc.save();
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/nusuk-personal-file.pdf');
      await file.writeAsBytes(pdfBytes, flush: true);
      if (!mounted) return;
      await SharePlus.instance.share(
        ShareParams(
          files: [
            XFile.fromData(
              Uint8List.fromList(pdfBytes),
              name: 'nusuk-personal-file.pdf',
              mimeType: 'application/pdf',
            ),
          ],
          text: 'ملف ${widget.profile.journeyYours} الكامل - ${widget.profile.displayName}',
        ),
      );
    } catch (_) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('لم يتم تجهيز الملف. حاول مرة أخرى', style: TextStyle(fontSize: 17))),
        );
      }
    } finally {
      entry.remove();
      if (mounted) {
        setState(() {
          _makingPdf = false;
          _pdfProgress = '';
        });
      }
    }
  }
}

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nusuk_hajj_omra/core/services/purchase_service.dart';
import 'package:nusuk_hajj_omra/features/premium/data/personal_guide.dart';
import 'package:nusuk_hajj_omra/features/premium/presentation/pages/premium_package_page.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  test('premium package keeps value preview and all sections', () {
    final page = File(
      'lib/features/premium/presentation/pages/premium_package_page.dart',
    ).readAsStringSync();
    for (final text in [
      'خطة أيامك جاهزة بالتفصيل',
      'بطاقة أمان إذا ضعت',
      'سجل دعاء أحبابك برابط',
      'صورك المهمة في مكان واحد',
      'شهادة حج وعمرة باسمك وصورتك',
      'قائمة تجهيز لا تنسى شيئا',
      'بلا إعلانات نهائيا',
      'مرة واحدة مدى الحياة',
      'ودعاء أهلك يصل إلى التطبيق ثم يحذف من الخادم',
      'QrImageView',
      'شاهد مثالا جاهزا',
      'معاينة فقط',
      '_locked',
      '_syncDuas',
      'nusuk.roidnet.com',
      'ملف رحلتك الكامل باسمك',
      'ملفي الكامل',
      'أدويتي وصحتي بلا نسيان',
      'مواعيدي وأرقامي المهمة',
      'HealthSection',
      'ScheduleSection',
      'PersonalFileSection',
      'لا يظهر رقم هاتفك في الرابط',
      'hero_makkah.webp',
      '_journeyChoice',
      'certificate_makkah.webp',
      'certificate_madinah.webp',
      'تصميم مكة',
      'تصميم المدينة',
      'ImagePicker',
      'عدّاد الطواف والسعي',
      'عبارات تنفعني إذا ضعت أو تعبت',
      'مصاريف رحلتي',
      'أرسل رابط طلب الدعاء',
      'duaFormUrl',
      '_copyPhoto',
      'InteractiveViewer',
      'أضف صورتي',
      'اضغط الشهادة لتفتح بملء الشاشة',
      'خطتي الشخصية المفصلة',
    ]) {
      expect(page, contains(text), reason: text);
    }
    // Free demo must stay read-only and the dua link must carry no
    // phone number and no GitHub Pages form.
    expect(page, isNot(contains('includePhoneInDuaLink')));
    expect(page, isNot(contains('github.io')));
    expect(page, contains('GestureDetector'));
    // No ads are added inside the premium package.
    expect(page, isNot(contains('BannerAdBlock')));
    expect(page, isNot(contains('NativeAdBlock')));
    // The nine section cards stay tall with the label over two full
    // lines in a slightly smaller font; words must never be cut.
    expect(page, contains('childAspectRatio: 1.25'));
    expect(page, isNot(contains('childAspectRatio: 1.9')));
    expect(page, contains('maxLines: 2, softWrap: true'));
    expect(page, contains('fontSize: 14, height: 1.25'));
    // The nine cards are not static or floating: banner, cards and
    // section content scroll together in one page, so the section
    // gets the full viewing area (Muhammad, 2027-01-02).
    expect(page, contains('CustomScrollView'));
    expect(page, contains('SliverToBoxAdapter'));
    expect(page, contains('Scrollable.ensureVisible'));
    expect(page, contains('AbsorbPointer'));
  });

  test('home entry opens the premium package', () {
    final home = File(
      'lib/features/home/presentation/pages/home_page.dart',
    ).readAsStringSync();
    expect(home, contains('_PremiumEntry()'));
    expect(home, contains('AppRoutes.premium'));
  });

  testWidgets('owner sees all nine package sections', (tester) async {
    SharedPreferences.setMockInitialValues({});
    PurchaseService.adsRemoved.value = true;
    addTearDown(() => PurchaseService.adsRemoved.value = false);
    // Narrow phone: all nine card labels must fit in full, uncut.
    tester.view.physicalSize = const Size(360, 740);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.reset);
    await tester.pumpWidget(
      const MaterialApp(home: PremiumPackagePage()),
    );
    await tester.pump(const Duration(milliseconds: 300));
    for (final text in ['خطتي', 'بطاقة الأمان', 'سجل الدعاء', 'صوري المهمة', 'شهادتي', 'قائمة التجهيز', 'ملفي الكامل', 'أدويتي وصحتي', 'مواعيدي وأرقامي']) {
      expect(find.text(text), findsWidgets, reason: text);
    }
    expect(tester.takeException(), isNull);
    expect(find.text('خطتي الشخصية المفصلة'), findsOneWidget);
    // Cards scroll away with the page instead of staying static:
    // after scrolling down, the section title rises to the top and
    // the first card leaves the screen, giving a larger viewing area.
    final titleBefore =
        tester.getTopLeft(find.text('خطتي الشخصية المفصلة')).dy;
    await tester.drag(find.byType(CustomScrollView), const Offset(0, -700));
    await tester.pumpAndSettle();
    final titleAfter =
        tester.getTopLeft(find.text('خطتي الشخصية المفصلة')).dy;
    expect(titleAfter, lessThan(titleBefore - 300));
    expect(tester.getTopLeft(find.text('خطتي')).dy, lessThan(0));
    expect(tester.takeException(), isNull);
  });

  testWidgets('non-owner sees value preview before paying', (tester) async {
    SharedPreferences.setMockInitialValues({});
    PurchaseService.adsRemoved.value = false;
    await tester.pumpWidget(
      const MaterialApp(home: PremiumPackagePage()),
    );
    await tester.pump(const Duration(milliseconds: 300));
    expect(find.text('عمرتك منظمة من أول يوم لآخر يوم'), findsOneWidget);
    expect(find.text('أنا ذاهب إلى'), findsOneWidget);
    await tester.scrollUntilVisible(find.text('خطة أيامك جاهزة بالتفصيل'), 300);
    expect(find.text('خطة أيامك جاهزة بالتفصيل'), findsOneWidget);
  });

  test('personal file is huge, detailed and personalized', () {
    PersonalGuideProfile profile(bool hajj) => PersonalGuideProfile(
          name: 'محمد عبد الله',
          isHajj: hajj,
          makkahDays: 5,
          madinahDays: 2,
          madinahFirst: false,
          pace: 1,
          mobility: 1,
          hotel: 'فندق قرب الحرم',
          companion: 'ابني أحمد',
          companionPhone: '0555',
          phone: '0555',
          health: 'دواء الضغط صباحا',
          startDateText: '1/1/2027',
        );
    for (final hajj in [false, true]) {
      final chapters = buildPersonalGuide(profile(hajj));
      expect(chapters.length, greaterThanOrEqualTo(24));
      expect(guideItemCount(chapters), greaterThanOrEqualTo(320));
      final all = chapters.map((c) => '${c.title} ${c.items.join(' ')}').join(' ');
      expect(all, contains('محمد عبد الله'));
      expect(all, contains('فندق قرب الحرم'));
      expect(all, contains('الطواف'));
      expect(all, contains('الروضة'));
      expect(all, isNot(contains('مخرجات')));
      // Latin digits only in the paid file.
      expect(RegExp(r'[\u0660-\u0669]').hasMatch(all), isFalse);
    }
    final hajj = buildPersonalGuide(profile(true));
    expect(hajj.map((c) => c.title).join(' '), contains('عرفة'));
    final file = File(
      'lib/features/premium/presentation/pages/personal_file_section.dart',
    ).readAsStringSync();
    expect(file, contains('احفظ ملفي كاملا PDF وشاركه'));
    expect(file, contains('pw.Document'));
    expect(file, contains('application/pdf'));
  });
}

import 'dart:convert';
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:image_picker/image_picker.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/purchase_service.dart';
import '../../../../core/theme/app_colors.dart';

/// Nusuk premium package: a personal Umrah companion.
///
/// Free preview shows the real value with sample data. The existing
/// lifetime entitlement unlocks the user's own plan, lost-person QR
/// card, dua registry, important-photos vault, certificate and
/// checklist, and removes ads. All personal data stays on the device.
/// Religious content in the app is untouched and stays open to all.
class PremiumPackagePage extends StatefulWidget {
  const PremiumPackagePage({super.key});

  @override
  State<PremiumPackagePage> createState() => _PremiumPackagePageState();
}

class _PremiumPackagePageState extends State<PremiumPackagePage> {
  static const _profileKey = 'premium_profile_v1';
  static const _duasKey = 'premium_duas_v1';
  static const _photosKey = 'premium_photos_v1';
  static const _checklistKey = 'premium_checklist_v1';

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _companion = TextEditingController();
  final _companionPhone = TextEditingController();
  final _hotel = TextEditingController();
  final _health = TextEditingController();
  final _duaName = TextEditingController();
  final _duaText = TextEditingController();
  final _certificateKey = GlobalKey();

  bool _isHajj = false;
  int _makkahDays = 5;
  int _madinahDays = 2;
  int _section = 0;
  bool _loaded = false;
  bool _busy = false;
  bool _demo = false;
  int _certDesign = 0;
  final _qrKey = GlobalKey();
  Package? _package;
  List<Map<String, dynamic>> _duas = [];
  List<Map<String, dynamic>> _photos = [];
  Set<String> _checked = {};

  static const _checklistItems = <String>[
    'جواز السفر والتأشيرة',
    'حجز الفندق والطيران',
    'ملابس الإحرام',
    'حزام بجيوب آمنة',
    'أدويتي اليومية',
    'شاحن الهاتف وبطارية إضافية',
    'سجادة صلاة خفيفة',
    'كيس للحذاء',
    'مناديل ومطهر بلا عطر',
    'نقود وبطاقة بنكية',
    'صورة من المستندات في الهاتف',
    'رقم المرافق محفوظ في الهاتف',
  ];

  @override
  void initState() {
    super.initState();
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name, _phone, _companion, _companionPhone, _hotel, _health,
      _duaName, _duaText,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_profileKey);
    if (raw != null) {
      final p = jsonDecode(raw) as Map<String, dynamic>;
      _name.text = p['name'] ?? '';
      _phone.text = p['phone'] ?? '';
      _companion.text = p['companion'] ?? '';
      _companionPhone.text = p['companionPhone'] ?? '';
      _hotel.text = p['hotel'] ?? '';
      _health.text = p['health'] ?? '';
      _isHajj = p['isHajj'] ?? false;
      _makkahDays = p['makkahDays'] ?? 5;
      _madinahDays = p['madinahDays'] ?? 2;
    }
    _duas = _decodeList(prefs.getString(_duasKey));
    _photos = _decodeList(prefs.getString(_photosKey));
    _checked = (prefs.getStringList(_checklistKey) ?? []).toSet();
    final package = await PurchaseService.loadRemoveAdsPackage();
    if (!mounted) return;
    setState(() {
      _package = package;
      _loaded = true;
    });
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> _saveProfile() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _profileKey,
      jsonEncode({
        'name': _name.text.trim(),
        'phone': _phone.text.trim(),
        'companion': _companion.text.trim(),
        'companionPhone': _companionPhone.text.trim(),
        'hotel': _hotel.text.trim(),
        'health': _health.text.trim(),
        'isHajj': _isHajj,
        'makkahDays': _makkahDays,
        'madinahDays': _madinahDays,
      }),
    );
    if (mounted) _message('تم حفظ معلوماتك في هاتفك فقط');
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(key, jsonEncode(value));
  }

  void _message(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text, style: const TextStyle(fontSize: 17))));
  }

  Future<void> _buy() async {
    final package = _package;
    if (package == null || _busy) return;
    setState(() => _busy = true);
    try {
      final owned = await PurchaseService.buyRemoveAds(package);
      if (!mounted) return;
      if (owned) _message('تم فتح باقة نسك كاملة. تقبل الله منك');
    } catch (_) {
      if (mounted) _message('لم يكتمل الشراء. لم يتم خصم أي مبلغ');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      final owned = await PurchaseService.restore();
      if (!mounted) return;
      _message(owned ? 'تمت استعادة الباقة' : 'لم نجد شراء سابقا على هذا الحساب');
    } catch (_) {
      if (mounted) _message('لم تتم الاستعادة. حاول مرة أخرى');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  String get _qrData {
    final lines = <String>[
      _isHajj ? 'بطاقة حاج - إذا وجدتني تائها ساعدني من فضلك' : 'بطاقة معتمر - إذا وجدتني تائها ساعدني من فضلك',
      'I am lost. Please help me and call my companion.',
      'الاسم: ${_name.text.trim().isEmpty ? 'غير مكتوب' : _name.text.trim()}',
      if (_phone.text.trim().isNotEmpty) 'هاتفي: ${_phone.text.trim()}',
      if (_companion.text.trim().isNotEmpty)
        'المرافق: ${_companion.text.trim()}',
      if (_companionPhone.text.trim().isNotEmpty)
        'هاتف المرافق: ${_companionPhone.text.trim()}',
      if (_hotel.text.trim().isNotEmpty) 'الفندق: ${_hotel.text.trim()}',
      if (_health.text.trim().isNotEmpty)
        'ملاحظة صحية مهمة: ${_health.text.trim()}',
    ];
    return lines.join('\n');
  }

  String get _journey => _isHajj ? 'الحج' : 'العمرة';
  String get _journeyYours => _isHajj ? 'حجك' : 'عمرتك';
  String get _journeyMine => _isHajj ? 'حجي' : 'عمرتي';

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('باقة نسك لحجك وعمرتك'),
        centerTitle: true,
      ),
      body: !_loaded
          ? const Center(child: CircularProgressIndicator())
          : ValueListenableBuilder<bool>(
              valueListenable: PurchaseService.adsRemoved,
              builder: (context, owned, _) =>
                  (owned || _demo) ? _ownedBody(owned: owned) : _previewBody(),
            ),
    );
  }

  // ---------- Preview: show the value before paying ----------

  Widget _previewBody() {
    final price = _package?.storeProduct.priceString;
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _hero(),
        const SizedBox(height: 16),
        _journeyChoice(),
        const SizedBox(height: 16),
        _bigButton('جرّب الباقة كاملة الآن', Icons.play_circle_fill_rounded, _startDemo),
        const SizedBox(height: 10),
        const Text('شاهد الخطة وبطاقة الأمان وسجل الدعاء والشهادة بمثال جاهز، قبل أن تدفع.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, height: 1.5)),
        const SizedBox(height: 16),
        _valueCard(
          Icons.calendar_month_rounded,
          'خطة أيامك جاهزة',
          'مثال: 5 أيام في مكة ويومان في المدينة. كل يوم تعرف '
              'ماذا تفعل الآن، بلا حيرة وبلا إنترنت.',
          _samplePlan(),
        ),
        _valueCard(
          Icons.qr_code_2_rounded,
          'بطاقة أمان إذا ضعت',
          'رمز فيه اسمك وفندقك ورقم مرافقك. من يجده يمسحه '
              'ويتصل بمرافقك. مهمة جدا لكبار السن.',
          _sampleQr(),
        ),
        _valueCard(
          Icons.favorite_rounded,
          'سجل دعاء أحبابك',
          'شارك طلب الدعاء مع أهلك، واجمع أدعيتهم مرتبة، '
              'واقرأها واحدا واحدا في الحرم وعلم على ما قرأته.',
          _sampleDuas(),
        ),
        _valueCard(
          Icons.photo_library_rounded,
          'صورك المهمة في مكان واحد',
          'صورة الفندق وجواز السفر والتذكرة ورمز الحجز، '
              'تصل إليها بضغطة واحدة حتى بلا إنترنت.',
          _samplePhotos(),
        ),
        _valueCard(
          Icons.workspace_premium_rounded,
          'شهادة حج وعمرة باسمك',
          'تصميم جميل باسمك وتاريخ رحلتك، تشاركه مع أهلك '
              'في واتساب والحالات.',
          _sampleCertificate(),
        ),
        _valueCard(
          Icons.checklist_rounded,
          'قائمة تجهيز لا تنسى شيئا',
          '12 شيئا مهما قبل السفر، تعلم عليها واحدا واحدا '
              'حتى تجهز حقيبتك باطمئنان.',
          null,
        ),
        _valueCard(
          Icons.block_rounded,
          'بلا إعلانات نهائيا',
          'تختفي كل الإعلانات من التطبيق للأبد، وكل محتوى '
              'الحج والعمرة يبقى مفتوحا للجميع كما هو.',
          null,
        ),
        const SizedBox(height: 8),
        Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: const Color(0xFFFFF8E1),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(color: AppColors.secondary, width: 1.5),
          ),
          child: Column(
            children: [
              Text(
                price == null ? 'دفعة واحدة مدى الحياة' : '$price مرة واحدة مدى الحياة',
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 8),
              const Text(
                'لا اشتراك ولا تجديد ولا دفع شهري. '
                'معلوماتك تبقى في هاتفك فقط ولا ترسل إلى أي مكان.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, height: 1.5),
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        _bigButton(
          _busy ? 'جار فتح المتجر...' : 'افتح باقة نسك كاملة',
          Icons.lock_open_rounded,
          _package == null ? null : _buy,
        ),
        if (_package == null) ...[
          const SizedBox(height: 10),
          const Text(
            'الشراء غير متاح حاليا من المتجر. حاول مرة أخرى لاحقا.',
            textAlign: TextAlign.center,
            style: TextStyle(fontSize: 16),
          ),
        ],
        const SizedBox(height: 10),
        OutlinedButton(
          onPressed: _busy ? null : _restore,
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(56),
            textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
          ),
          child: const Text('استعادة شراء سابق'),
        ),
        const SizedBox(height: 24),
      ],
    );
  }

  Widget _hero() {
    return ClipRRect(
      borderRadius: BorderRadius.circular(24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Image.asset(
            'assets/premium/hero_makkah.webp',
            height: 230,
            fit: BoxFit.cover,
          ),
          Container(
            color: const Color(0xFF063B2A),
            padding: const EdgeInsets.fromLTRB(20, 18, 20, 20),
            child: Column(
              children: [
                Text(
                  _isHajj ? 'حجك منظم من أول يوم لآخر يوم' : 'عمرتك منظمة من أول يوم لآخر يوم',
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 27, fontWeight: FontWeight.bold, height: 1.4),
                ),
                const SizedBox(height: 8),
                const Text(
                  'خطة وبطاقة أمان وسجل دعاء وشهادة باسمك.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: Colors.white, fontSize: 18, height: 1.5),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _journeyChoice() {
    Widget option(String label, bool hajj) {
      final selected = _isHajj == hajj;
      return Expanded(
        child: InkWell(
          onTap: () => setState(() => _isHajj = hajj),
          borderRadius: BorderRadius.circular(18),
          child: Container(
            height: 72,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? AppColors.primary : Colors.white,
              borderRadius: BorderRadius.circular(18),
              border: Border.all(color: AppColors.primary, width: 2),
            ),
            child: Text(
              label,
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: selected ? Colors.white : AppColors.primary),
            ),
          ),
        ),
      );
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('أنا ذاهب إلى', textAlign: TextAlign.center, style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        Row(children: [option('عمرة', false), const SizedBox(width: 12), option('حج', true)]),
      ],
    );
  }

  void _startDemo() {
    if (_name.text.trim().isEmpty) {
      _name.text = 'محمد عبد الله';
      _phone.text = '0555 000 0000';
      _companion.text = 'ابني أحمد';
      _companionPhone.text = '0555 111 1111';
      _hotel.text = 'فندق قرب الحرم - مكة المكرمة';
      _health.text = 'أتناول دواء الضغط صباحا';
    }
    if (_duas.isEmpty) {
      _duas = [
        {'name': 'أمي', 'text': 'ادع لي بالشفاء والعافية', 'done': true},
        {'name': 'أخي أحمد', 'text': 'ادع لي بالرزق الحلال', 'done': false},
        {'name': 'جارتي أم سارة', 'text': 'ادع لابني بالنجاح', 'done': false},
      ];
    }
    setState(() { _demo = true; _section = 4; });
  }

  Widget _valueCard(IconData icon, String title, String body, Widget? sample) {
    return Card(
      margin: const EdgeInsets.only(bottom: 14),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      child: Padding(
        padding: const EdgeInsets.all(18),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                CircleAvatar(
                  radius: 26,
                  backgroundColor: AppColors.primary.withValues(alpha: 0.12),
                  child: Icon(icon, size: 30, color: AppColors.primary),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    title,
                    style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),
            Text(body, style: const TextStyle(fontSize: 18, height: 1.6)),
            if (sample != null) ...[
              const SizedBox(height: 14),
              sample,
            ],
          ],
        ),
      ),
    );
  }

  Widget _samplePlan() {
    if (_isHajj) {
      return Column(
        children: [
          _dayRow('يوم التروية', 'الذهاب إلى منى والمبيت فيها بهدوء'),
          _dayRow('يوم عرفة', 'الوقوف بعرفة والدعاء حتى الغروب'),
          _dayRow('أيام التشريق', 'رمي الجمرات في منى، ثم طواف الوداع'),
        ],
      );
    }
    return Column(
      children: [
        _dayRow('اليوم 1 - مكة', 'الوصول والراحة ثم العمرة بهدوء'),
        _dayRow('اليوم 2 - مكة', 'صلاة الفجر في الحرم وطواف خفيف'),
        _dayRow('اليوم 6 - المدينة', 'الصلاة في المسجد النبوي وزيارة الروضة'),
      ],
    );
  }

  Widget _dayRow(String day, String task) {
    return Container(
      margin: const EdgeInsets.only(bottom: 8),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: AppColors.primary.withValues(alpha: 0.07),
        borderRadius: BorderRadius.circular(14),
      ),
      child: Row(
        children: [
          const Icon(Icons.check_circle_rounded, color: AppColors.primary),
          const SizedBox(width: 10),
          Expanded(
            child: Text('$day: $task', style: const TextStyle(fontSize: 17, height: 1.5)),
          ),
        ],
      ),
    );
  }

  Widget _sampleQr() {
    return Center(
      child: Column(
        children: [
          Container(
            padding: const EdgeInsets.all(14),
            decoration: BoxDecoration(
              color: Colors.white,
              borderRadius: BorderRadius.circular(16),
              border: Border.all(color: AppColors.secondary, width: 2),
            ),
            child: QrImageView(
              data: 'مثال: محمد - الفندق قرب الحرم - المرافق ابنه أحمد',
              size: 170,
            ),
          ),
          const SizedBox(height: 8),
          const Text(
            'مثال فقط. بطاقتك أنت تحمل معلوماتك أنت.',
            style: TextStyle(fontSize: 16, color: AppColors.textSecondary),
          ),
        ],
      ),
    );
  }

  Widget _sampleDuas() {
    return Column(
      children: [
        _dayRow('أمي', 'ادع لي بالشفاء والعافية'),
        _dayRow('أخي أحمد', 'ادع لي بالرزق الحلال'),
        _dayRow('جارتي أم سارة', 'ادع لابني بالنجاح'),
      ],
    );
  }

  Widget _samplePhotos() {
    const labels = ['الفندق', 'جواز السفر', 'التذكرة', 'رمز الحجز'];
    const icons = [
      Icons.hotel_rounded, Icons.badge_rounded,
      Icons.flight_rounded, Icons.qr_code_rounded,
    ];
    return GridView.count(
      crossAxisCount: 4,
      shrinkWrap: true,
      physics: const NeverScrollableScrollPhysics(),
      mainAxisSpacing: 8,
      crossAxisSpacing: 8,
      children: [
        for (var i = 0; i < labels.length; i++)
          Container(
            decoration: BoxDecoration(
              color: AppColors.primary.withValues(alpha: 0.08),
              borderRadius: BorderRadius.circular(14),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icons[i], size: 30, color: AppColors.primary),
                const SizedBox(height: 4),
                Text(labels[i], style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold)),
              ],
            ),
          ),
      ],
    );
  }

  Widget _sampleCertificate() {
    final now = DateTime.now();
    return Column(children: [
      _certDesignPicker(),
      const SizedBox(height: 12),
      RepaintBoundary(key: _certificateKey, child: _certificateCard('محمد عبد الله', '${now.day}/${now.month}/${now.year}')),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: _shareCertificate, icon: const Icon(Icons.share_rounded), label: const Text('شارك هذا المثال'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
    ]);
  }

  Widget _certDesignPicker() {
    return Row(children: [
      for (var i = 0; i < 2; i++) ...[
        Expanded(child: ChoiceChip(label: Text(i == 0 ? 'تصميم مكة' : 'تصميم المدينة', style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), selected: _certDesign == i, onSelected: (_) => setState(() => _certDesign = i), selectedColor: AppColors.secondary, padding: const EdgeInsets.symmetric(vertical: 12))),
        if (i == 0) const SizedBox(width: 10),
      ],
    ]);
  }

  Widget _certificateCard(String name, String subtitle) {
    final asset = _certDesign == 0 ? 'assets/premium/certificate_makkah.webp' : 'assets/premium/certificate_madinah.webp';
    return AspectRatio(
      aspectRatio: 9 / 16,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(22),
        child: Stack(children: [
          Positioned.fill(child: Image.asset(asset, fit: BoxFit.cover)),
          Positioned(left: 28, right: 28, bottom: 34, child: Column(children: [
            Text('الحمد لله الذي أكرمني بـ$_journey', textAlign: TextAlign.center, style: TextStyle(color: Color(0xFFF3D27A), fontSize: 19, fontWeight: FontWeight.bold, height: 1.4)),
            const SizedBox(height: 10),
            Text(name.isEmpty ? 'اسمك هنا' : name, textAlign: TextAlign.center, maxLines: 2, style: const TextStyle(color: Colors.white, fontSize: 31, fontWeight: FontWeight.bold, height: 1.3)),
            const SizedBox(height: 8),
            Container(width: 90, height: 2, color: const Color(0xFFF3D27A)),
            const SizedBox(height: 8),
            Text(subtitle, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 17)),
            const SizedBox(height: 6),
            const Text('تقبل الله منا ومنكم صالح الأعمال', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 16, height: 1.4)),
          ])),
          if (_demo) Positioned(top: 18, left: 18, child: Container(padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 7), decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.55), borderRadius: BorderRadius.circular(30)), child: const Text('معاينة', style: TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold)))),
        ]),
      ),
    );
  }

  Widget _bigButton(String label, IconData icon, VoidCallback? onPressed) {
    return ElevatedButton.icon(
      onPressed: onPressed,
      icon: Icon(icon, size: 28),
      label: Text(label),
      style: ElevatedButton.styleFrom(
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        minimumSize: const Size.fromHeight(68),
        textStyle: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      ),
    );
  }

  // ---------- Owned: the real package ----------

  Widget _ownedBody({required bool owned}) {
    final sections = <(IconData, String)>[
      (Icons.calendar_month_rounded, 'خطتي'),
      (Icons.qr_code_2_rounded, 'بطاقة الأمان'),
      (Icons.favorite_rounded, 'سجل الدعاء'),
      (Icons.photo_library_rounded, 'صوري المهمة'),
      (Icons.workspace_premium_rounded, 'شهادتي'),
      (Icons.checklist_rounded, 'قائمة التجهيز'),
    ];
    return Column(
      children: [
        if (!owned)
          Container(width: double.infinity, color: const Color(0xFFFFF8E1), padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Column(children: [
            const Text('هذا مثال جاهز للتجربة. جرّب كل قسم، وبعد الشراء تصبح الباقة بمعلوماتك أنت.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, height: 1.5)),
            const SizedBox(height: 10),
            Row(children: [
              Expanded(child: _bigButton(_busy ? 'جار فتح المتجر...' : 'افتحها بمعلوماتي', Icons.lock_open_rounded, _package == null ? null : _buy)),
              const SizedBox(width: 10),
              OutlinedButton(onPressed: () => setState(() => _demo = false), style: OutlinedButton.styleFrom(minimumSize: const Size(110, 68), textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), child: const Text('رجوع')),
            ]),
          ])),
        SizedBox(
          height: 104,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.all(12),
            itemCount: sections.length,
            separatorBuilder: (_, _) => const SizedBox(width: 10),
            itemBuilder: (context, i) {
              final selected = _section == i;
              return InkWell(
                onTap: () => setState(() => _section = i),
                borderRadius: BorderRadius.circular(16),
                child: Container(
                  width: 116,
                  decoration: BoxDecoration(
                    color: selected ? AppColors.primary : Colors.white,
                    borderRadius: BorderRadius.circular(16),
                    border: Border.all(color: AppColors.primary),
                  ),
                  child: Column(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(
                        sections[i].$1,
                        size: 30,
                        color: selected ? Colors.white : AppColors.primary,
                      ),
                      const SizedBox(height: 5),
                      Text(
                        sections[i].$2,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.bold,
                          color: selected ? Colors.white : AppColors.textPrimary,
                        ),
                      ),
                    ],
                  ),
                ),
              );
            },
          ),
        ),
        Expanded(
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
            children: [
              if (_section == 0) ..._planSection(),
              if (_section == 1) ..._qrSection(),
              if (_section == 2) ..._duaSection(),
              if (_section == 3) ..._photosSection(),
              if (_section == 4) ..._certificateSection(),
              if (_section == 5) ..._checklistSection(),
            ],
          ),
        ),
      ],
    );
  }

  Widget _title(String text) => Padding(
        padding: const EdgeInsets.only(bottom: 12),
        child: Text(
          text,
          style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold, height: 1.4),
        ),
      );

  Widget _field(
    TextEditingController controller,
    String label,
    IconData icon, {
    TextInputType? keyboard,
  }) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: TextField(
        controller: controller,
        keyboardType: keyboard,
        style: const TextStyle(fontSize: 19),
        decoration: InputDecoration(
          labelText: label,
          labelStyle: const TextStyle(fontSize: 18),
          prefixIcon: Icon(icon, size: 28),
          border: OutlineInputBorder(borderRadius: BorderRadius.circular(16)),
          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
        ),
      ),
    );
  }

  Widget _stepper(String label, int value, ValueChanged<int> onChanged) {
    return Container(
      margin: const EdgeInsets.only(bottom: 14),
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.grey.shade300),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(label, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
          ),
          IconButton(
            onPressed: value > 0 ? () => onChanged(value - 1) : null,
            icon: const Icon(Icons.remove_circle_rounded, size: 40),
            color: AppColors.primary,
          ),
          Text('$value', style: const TextStyle(fontSize: 26, fontWeight: FontWeight.bold)),
          IconButton(
            onPressed: value < 30 ? () => onChanged(value + 1) : null,
            icon: const Icon(Icons.add_circle_rounded, size: 40),
            color: AppColors.primary,
          ),
        ],
      ),
    );
  }

  List<Widget> _planSection() {
    final days = <Widget>[];
    var day = 1;
    for (var i = 0; i < _makkahDays; i++, day++) {
      days.add(_dayRow(
        'اليوم $day - مكة المكرمة',
        i == 0
            ? 'الوصول والراحة، ثم أداء العمرة بهدوء وبلا عجلة'
            : i == _makkahDays - 1
                ? 'طواف الوداع وتجهيز الحقائب'
                : 'الصلاة في الحرم، وطواف خفيف، وراحة كافية',
      ));
    }
    for (var i = 0; i < _madinahDays; i++, day++) {
      days.add(_dayRow(
        'اليوم $day - المدينة المنورة',
        i == 0
            ? 'الوصول والصلاة في المسجد النبوي'
            : 'الصلاة في المسجد النبوي وزيارة الأماكن المباركة بهدوء',
      ));
    }
    return [
      _title('خطتي الشخصية'),
      _journeyChoice(),
      const SizedBox(height: 16),
      const Text(
        'اكتب معلوماتك مرة واحدة، وستعمل خطتك وبطاقة الأمان وشهادتك. '
        'كل شيء يبقى في هاتفك فقط.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      _field(_name, 'اسمي الكامل', Icons.person_rounded),
      _field(_phone, 'رقم هاتفي', Icons.phone_rounded, keyboard: TextInputType.phone),
      _field(_companion, 'اسم المرافق', Icons.people_rounded),
      _field(_companionPhone, 'رقم هاتف المرافق', Icons.phone_in_talk_rounded,
          keyboard: TextInputType.phone),
      _field(_hotel, 'اسم الفندق ومدينته', Icons.hotel_rounded),
      _field(_health, 'ملاحظة صحية مهمة (اختياري)', Icons.medical_information_rounded),
      _stepper('أيامي في مكة', _makkahDays, (v) => setState(() => _makkahDays = v)),
      _stepper('أيامي في المدينة', _madinahDays, (v) => setState(() => _madinahDays = v)),
      _bigButton('احفظ معلوماتي وخطتي', Icons.save_rounded, _saveProfile),
      const SizedBox(height: 20),
      _bigButton('شارك خطتي مع عائلتي', Icons.share_rounded, () {
        SharePlus.instance.share(ShareParams(text: 'خطة $_journeyMine: $_makkahDays أيام في مكة المكرمة و$_madinahDays أيام في المدينة المنورة. الفندق: ${_hotel.text.trim()}. المرافق: ${_companion.text.trim()} ${_companionPhone.text.trim()}'));
      }),
      const SizedBox(height: 20),
      if (_isHajj) ...[
        _title('أيام الحج'),
        _dayRow('8 ذو الحجة - يوم التروية', 'الذهاب إلى منى والمبيت فيها'),
        _dayRow('9 ذو الحجة - يوم عرفة', 'الوقوف بعرفة والدعاء حتى الغروب، ثم المبيت بمزدلفة'),
        _dayRow('10 ذو الحجة - يوم النحر', 'رمي جمرة العقبة، ثم طواف الإفاضة والسعي'),
        _dayRow('11 و12 ذو الحجة', 'المبيت بمنى ورمي الجمرات بعد الزوال'),
        _dayRow('آخر يوم في مكة', 'طواف الوداع قبل السفر'),
        const SizedBox(height: 12),
      ],
      _title('أيامي مرتبة'),
      if (days.isEmpty)
        const Text('اختر عدد أيامك في مكة والمدينة لتظهر خطتك.',
            style: TextStyle(fontSize: 18)),
      ...days,
    ];
  }

  List<Widget> _qrSection() {
    return [
      _title('بطاقة الأمان إذا ضعت'),
      const Text(
        'إذا ضعت أو تعبت، من يجدك يمسح هذا الرمز فيرى اسمك وفندقك '
        'ورقم مرافقك ويتصل به. اجعل صورة لهذه الشاشة خلفية لهاتفك.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 18),
      Center(
        child: RepaintBoundary(
          key: _qrKey,
          child: Container(
          padding: const EdgeInsets.all(18),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(20),
            border: Border.all(color: AppColors.secondary, width: 2.5),
          ),
          child: Column(
            children: [
              Text(
                _name.text.trim().isEmpty ? 'اكتب اسمك في قسم خطتي أولا' : _name.text.trim(),
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 14),
              QrImageView(data: _qrData, size: 250),
              const SizedBox(height: 12),
              const Text(
                'إذا وجدتني تائها، ساعدني من فضلك',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold, color: AppColors.primary),
              ),
            ],
          ),
          ),
        ),
      ),
      const SizedBox(height: 18),
      _bigButton('شارك معلومات الأمان مع مرافقي', Icons.share_rounded, () {
        SharePlus.instance.share(ShareParams(text: _qrData));
      }),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: _shareQrCard, icon: const Icon(Icons.image_rounded), label: const Text('شارك بطاقة الأمان كصورة'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(58), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
      const SizedBox(height: 12),
      const Text(
        'لا تشارك هذه البطاقة إلا مع من تثق به، لأنها تحمل رقم هاتفك وفندقك.',
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 16, color: AppColors.textSecondary, height: 1.5),
      ),
    ];
  }

  List<Widget> _duaSection() {
    final done = _duas.where((d) => d['done'] == true).length;
    return [
      _title('سجل دعاء أحبابي'),
      const Text(
        'اطلب من أهلك أن يرسلوا لك ما يدعون به، واكتبه هنا مرتبا. '
        'في الحرم اقرأه واحدا واحدا وعلم على ما قرأته.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      _bigButton('اطلب الدعاء من أحبابي', Icons.share_rounded, () {
        SharePlus.instance.share(ShareParams(
          text: 'السلام عليكم، أنا ذاهب إلى $_journey إن شاء الله. '
              'اكتب لي هنا ما تريد أن أدعو لك به، وسأدعو لك في الحرم بإذن الله.',
        ));
      }),
      const SizedBox(height: 20),
      _field(_duaName, 'اسم صاحب الدعاء', Icons.person_rounded),
      _field(_duaText, 'ماذا أدعو له؟', Icons.favorite_rounded),
      _bigButton('أضف هذا الدعاء', Icons.add_rounded, () async {
        if (_duaName.text.trim().isEmpty || _duaText.text.trim().isEmpty) {
          _message('اكتب الاسم والدعاء أولا');
          return;
        }
        setState(() {
          _duas.add({
            'name': _duaName.text.trim(),
            'text': _duaText.text.trim(),
            'done': false,
          });
          _duaName.clear();
          _duaText.clear();
        });
        await _saveList(_duasKey, _duas);
      }),
      const SizedBox(height: 20),
      if (_duas.isNotEmpty)
        Text(
          'دعوت لـ $done من ${_duas.length}',
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
        ),
      const SizedBox(height: 10),
      for (var i = 0; i < _duas.length; i++)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            contentPadding: const EdgeInsets.all(14),
            leading: IconButton(
              onPressed: () async {
                setState(() => _duas[i]['done'] = _duas[i]['done'] != true);
                await _saveList(_duasKey, _duas);
              },
              icon: Icon(
                _duas[i]['done'] == true
                    ? Icons.check_circle_rounded
                    : Icons.radio_button_unchecked_rounded,
                size: 38,
                color: AppColors.primary,
              ),
            ),
            title: Text(
              _duas[i]['name'] as String,
              style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
            ),
            subtitle: Text(
              _duas[i]['text'] as String,
              style: const TextStyle(fontSize: 18, height: 1.5),
            ),
            trailing: IconButton(
              onPressed: () async {
                setState(() => _duas.removeAt(i));
                await _saveList(_duasKey, _duas);
              },
              icon: const Icon(Icons.delete_rounded, size: 30, color: AppColors.error),
            ),
          ),
        ),
    ];
  }

  List<Widget> _photosSection() {
    return [
      _title('صوري المهمة'),
      const Text(
        'احفظ صورة الفندق وجواز السفر والتذكرة ورمز الحجز هنا، '
        'لتصل إليها بسرعة حتى بلا إنترنت. الصور تبقى في هاتفك.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      _bigButton('أضف صورة مهمة', Icons.add_a_photo_rounded, _addPhoto),
      const SizedBox(height: 18),
      if (_photos.isEmpty)
        const Text('لا صور بعد. اضغط الزر الأخضر وأضف أول صورة.',
            style: TextStyle(fontSize: 18)),
      for (var i = 0; i < _photos.length; i++)
        Card(
          margin: const EdgeInsets.only(bottom: 14),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              if (File(_photos[i]['path'] as String).existsSync())
                Image.file(
                  File(_photos[i]['path'] as String),
                  height: 220,
                  width: double.infinity,
                  fit: BoxFit.cover,
                )
              else
                const Padding(
                  padding: EdgeInsets.all(20),
                  child: Text('هذه الصورة لم تعد موجودة في الهاتف',
                      style: TextStyle(fontSize: 17)),
                ),
              Padding(
                padding: const EdgeInsets.all(14),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _photos[i]['label'] as String,
                        style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                      ),
                    ),
                    TextButton.icon(
                      onPressed: () async {
                        setState(() => _photos.removeAt(i));
                        await _saveList(_photosKey, _photos);
                      },
                      icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                      label: const Text('حذف', style: TextStyle(fontSize: 18, color: AppColors.error)),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
    ];
  }

  Future<void> _addPhoto() async {
    final label = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('ما هذه الصورة؟', style: TextStyle(fontSize: 22)),
        children: [
          for (final option in ['الفندق', 'جواز السفر', 'التذكرة', 'رمز الحجز', 'صورة أخرى'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 10),
                child: Text(option, style: const TextStyle(fontSize: 20)),
              ),
            ),
        ],
      ),
    );
    if (label == null || !mounted) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery);
    if (picked == null || !mounted) return;
    setState(() => _photos.add({'label': label, 'path': picked.path}));
    await _saveList(_photosKey, _photos);
  }

  List<Widget> _certificateSection() {
    final now = DateTime.now();
    final date = '${now.day}/${now.month}/${now.year}';
    return [
      _title('شهادة $_journeyMine'),
      const Text(
        'شاركها مع أهلك بعد رحلتك. اكتب اسمك في قسم خطتي ليظهر هنا.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 18),
      _certDesignPicker(),
      const SizedBox(height: 14),
      RepaintBoundary(
        key: _certificateKey,
        child: _certificateCard(_name.text.trim(), date),
      ),
      const SizedBox(height: 18),
      _bigButton('شارك شهادتي', Icons.share_rounded, _shareCertificate),
    ];
  }

  Future<void> _shareQrCard() async {
    try {
      final boundary = _qrKey.currentContext!.findRenderObject() as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('no image');
      await SharePlus.instance.share(ShareParams(files: [XFile.fromData(bytes.buffer.asUint8List(), name: 'nusuk-safety-card.png', mimeType: 'image/png')], text: 'بطاقة الأمان الخاصة بي في $_journey. احتفظ بها عندك.'));
    } catch (_) {
      if (mounted) _message('لم تتم المشاركة. حاول مرة أخرى');
    }
  }

  Future<void> _shareCertificate() async {
    try {
      final boundary = _certificateKey.currentContext!.findRenderObject()
          as RenderRepaintBoundary;
      final image = await boundary.toImage(pixelRatio: 3);
      final bytes = await image.toByteData(format: ui.ImageByteFormat.png);
      if (bytes == null) throw StateError('no image');
      await SharePlus.instance.share(ShareParams(
        files: [
          XFile.fromData(
            bytes.buffer.asUint8List(),
            name: 'nusuk-certificate.png',
            mimeType: 'image/png',
          ),
        ],
        text: 'الحمد لله الذي أكرمني بـ$_journey. تقبل الله منا ومنكم صالح الأعمال.',
      ));
    } catch (_) {
      if (mounted) _message('لم تتم المشاركة. حاول مرة أخرى');
    }
  }

  List<Widget> _checklistSection() {
    return [
      _title('قائمة التجهيز'),
      Text(
        'جهزت ${_checked.length} من ${_checklistItems.length}. '
        'علم على كل شيء تضعه في حقيبتك.',
        style: const TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      LinearProgressIndicator(value: _checklistItems.isEmpty ? 0 : _checked.length / _checklistItems.length, minHeight: 14, borderRadius: BorderRadius.circular(20), color: AppColors.primary, backgroundColor: AppColors.primary.withValues(alpha: 0.12)),
      const SizedBox(height: 16),
      for (final item in _checklistItems)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: CheckboxListTile(
            value: _checked.contains(item),
            onChanged: (value) async {
              setState(() {
                if (value == true) {
                  _checked.add(item);
                } else {
                  _checked.remove(item);
                }
              });
              final prefs = await SharedPreferences.getInstance();
              await prefs.setStringList(_checklistKey, _checked.toList());
            },
            title: Text(item, style: const TextStyle(fontSize: 20, height: 1.4)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
        ),
    ];
  }
}

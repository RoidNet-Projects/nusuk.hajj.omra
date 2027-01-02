import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:ui' as ui;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';
import 'package:purchases_flutter/purchases_flutter.dart';
import 'package:qr_flutter/qr_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';

import '../../../../core/services/purchase_service.dart';
import '../../../../core/theme/app_colors.dart';
import '../../data/personal_guide.dart';
import 'health_schedule_sections.dart';
import 'personal_file_section.dart';

/// Nusuk premium package: a personal Umrah companion.
///
/// Free preview shows the real value with sample data. The existing
/// lifetime entitlement unlocks the user's own plan, lost-person QR
/// card, dua registry, important-photos vault, certificate and
/// checklist, and removes ads. Personal data stays on the device,
/// except a dua sent through the family link: it waits in a private
/// inbox under a long random code and is deleted from the server as
/// soon as this app receives it (90 days at most). The free demo is
/// a read-only sample; no real use, saving or sharing before buying.
/// Religious content in the app is untouched and stays open to all.
class PremiumPackagePage extends StatefulWidget {
  const PremiumPackagePage({super.key, this.initialSection = 0, this.importData});

  final int initialSection;
  final String? importData;

  @override
  State<PremiumPackagePage> createState() => _PremiumPackagePageState();
}

class _PremiumPackagePageState extends State<PremiumPackagePage> {
  static const _profileKey = 'premium_profile_v1';
  static const _duasKey = 'premium_duas_v1';
  static const _photosKey = 'premium_photos_v1';
  static const _checklistKey = 'premium_checklist_v1';
  static const _planDoneKey = 'premium_plan_done_v1';
  static const _expensesKey = 'premium_expenses_v1';
  static const duaFormUrl = 'https://nusuk.roidnet.com/';
  static const duaApiUrl = 'https://nusuk.roidnet.com/dua';

  final _name = TextEditingController();
  final _phone = TextEditingController();
  final _companion = TextEditingController();
  final _companionPhone = TextEditingController();
  final _hotel = TextEditingController();
  final _health = TextEditingController();
  final _duaName = TextEditingController();
  final _duaText = TextEditingController();
  final _importDua = TextEditingController();
  final _expenseLabel = TextEditingController();
  final _expenseAmount = TextEditingController();
  final _certificateKey = GlobalKey();

  bool _isHajj = false;
  bool _madinahFirst = false;
  int _makkahDays = 5;
  int _madinahDays = 2;
  int _pace = 1; // 0 calm, 1 balanced, 2 active
  int _mobility = 0; // 0 easy, 1 elderly, 2 wheelchair
  int _tawaf = 0;
  int _sai = 0;
  int _section = 0;
  DateTime? _startDate;
  DateTime? _certificateDate;
  String? _certificatePhotoPath;
  String _duaCode = '';
  bool _loaded = false;
  bool _busy = false;
  bool _demo = false;
  int _certDesign = 0;
  final _qrKey = GlobalKey();
  final _demoScroll = ScrollController();
  final _sectionContentKey = GlobalKey();
  bool _syncingDuas = false;

  /// Free demo is a read-only sample, never real use.
  bool get _locked => _demo && !PurchaseService.packageOwned.value;
  Package? _package;
  List<Map<String, dynamic>> _duas = [];
  List<Map<String, dynamic>> _photos = [];
  List<Map<String, dynamic>> _expenses = [];
  Set<String> _checked = {};
  Set<String> _planDone = {};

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
    'نسخة ورقية من الحجز والفندق',
    'بطاقة الأمان مطبوعة أو خلفية للهاتف',
    'أدوية في حقيبة اليد لا الشحن',
    'ملابس مريحة وحذاء مشي مجرب',
    'جوارب إضافية وملابس داخلية',
    'مقص صغير للتحلل في الحقيبة المشحونة',
    'أكياس صغيرة للملابس والأغراض',
    'محول كهرباء مناسب للسعودية',
    'شريحة اتصال أو باقة إنترنت',
    'مبلغ صغير نقدا بالريال',
    'هدايا خفيفة لا تثقل الحقيبة',
    'نقطة لقاء مع المرافق إذا افترقنا',
  ];

  @override
  void initState() {
    super.initState();
    _section = widget.initialSection.clamp(0, 8);
    _load();
  }

  @override
  void dispose() {
    for (final c in [
      _name, _phone, _companion, _companionPhone, _hotel, _health,
      _duaName, _duaText, _importDua, _expenseLabel, _expenseAmount,
    ]) {
      c.dispose();
    }
    _demoScroll.dispose();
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
      _madinahFirst = p['madinahFirst'] ?? false;
      _makkahDays = p['makkahDays'] ?? 5;
      _madinahDays = p['madinahDays'] ?? 2;
      _pace = p['pace'] ?? 1;
      _mobility = p['mobility'] ?? 0;
      _tawaf = p['tawaf'] ?? 0;
      _sai = p['sai'] ?? 0;
      _duaCode = p['duaCode'] ?? '';
      _certificatePhotoPath = p['certificatePhotoPath'];
      _startDate = DateTime.tryParse(p['startDate'] ?? '');
      _certificateDate = DateTime.tryParse(p['certificateDate'] ?? '');
    }
    _duas = _decodeList(prefs.getString(_duasKey));
    _photos = _decodeList(prefs.getString(_photosKey));
    _checked = (prefs.getStringList(_checklistKey) ?? []).toSet();
    _planDone = (prefs.getStringList(_planDoneKey) ?? []).toSet();
    _expenses = _decodeList(prefs.getString(_expensesKey));
    if (_duaCode.length < 32) {
      // Long random capability code: the family link carries it, so it
      // must not be guessable. Legacy 10-character codes are replaced.
      const chars = 'ABCDEFGHJKLMNPQRSTUVWXYZabcdefghjkmnpqrstuvwxyz23456789-_';
      final random = Random.secure();
      _duaCode = List.generate(43, (_) => chars[random.nextInt(chars.length)]).join();
    }
    final package = await PurchaseService.loadPremiumPackage();
    if (!mounted) return;
    if (!mounted) return;
    setState(() {
      _package = package;
      _loaded = true;
    });
    if (widget.importData != null && widget.importData!.isNotEmpty) {
      if (PurchaseService.packageOwned.value) {
        await _importDuaData(widget.importData!);
      } else if (mounted) {
        _message('سجل الدعاء جزء من باقة نسك. افتح الباقة ليصلك الدعاء هنا');
      }
    }
    if (PurchaseService.packageOwned.value) {
      await _syncDuas(silent: true);
    }
  }

  List<Map<String, dynamic>> _decodeList(String? raw) {
    if (raw == null) return [];
    return (jsonDecode(raw) as List)
        .map((e) => Map<String, dynamic>.from(e as Map))
        .toList();
  }

  Future<void> _saveProfile() async {
    if (_locked) return;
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
        'madinahFirst': _madinahFirst,
        'makkahDays': _makkahDays,
        'madinahDays': _madinahDays,
        'pace': _pace,
        'mobility': _mobility,
        'tawaf': _tawaf,
        'sai': _sai,
        'duaCode': _duaCode,
        'certificatePhotoPath': _certificatePhotoPath,
        'startDate': _startDate?.toIso8601String(),
        'certificateDate': _certificateDate?.toIso8601String(),
      }),
    );
    if (mounted) _message('تم حفظ معلوماتك في هاتفك فقط');
  }

  Future<void> _saveList(String key, List<Map<String, dynamic>> value) async {
    if (_locked) return;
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
      final owned = await PurchaseService.buyPremium(package);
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
      final (_, owned) = await PurchaseService.restore();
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
              valueListenable: PurchaseService.packageOwned,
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
        _bigButton('شاهد مثالا جاهزا', Icons.play_circle_fill_rounded, _startDemo),
        const SizedBox(height: 10),
        const Text('معاينة فقط بمثال جاهز: ترى كل قسم، ولا تستعمل الباقة بمعلوماتك إلا بعد الشراء.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, height: 1.5)),
        const SizedBox(height: 16),
        _valueCard(
          Icons.menu_book_rounded,
          'ملف رحلتك الكامل باسمك',
          'دليل ضخم مكتوب لك أنت: قبل السفر بشهر، حقيبتك قطعة قطعة، '
              'الإحرام والطواف والسعي خطوة خطوة، يومك ساعة بساعة، '
              'المدينة والروضة، الصحة والمال والنقل، وإذا ضعت ماذا تفعل. '
              'ابحث فيه، واحفظه كاملا PDF باسمك وشاركه مع أهلك ومرافقك.',
          _sampleFile(),
        ),
        _valueCard(
          Icons.calendar_month_rounded,
          'خطة أيامك جاهزة بالتفصيل',
          'مثال: 5 أيام في مكة ويومان في المدينة. كل يوم مرتب '
              'صباحا وظهرا ومساء، مع راحة وصلاة ودعاء وتنقل، '
              'وعلامة على ما أنجزته، وبلا إنترنت.',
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
          'سجل دعاء أحبابك برابط',
          'أرسل رابطا لأهلك، يكتبون اسمهم ودعاءهم، فيصل '
              'إلى سجلك هنا تلقائيا مرتبا. اقرأه واحدا واحدا '
              'في الحرم وعلم على ما قرأته.',
          _sampleDuas(),
        ),
        _valueCard(
          Icons.photo_library_rounded,
          'صورك المهمة في مكان واحد',
          'صورة الفندق وجواز السفر والتذكرة ورمز الحجز. '
              'تنسخ داخل التطبيق، وتفتح بملء الشاشة مع تكبير، '
              'حتى بلا إنترنت.',
          _samplePhotos(),
        ),
        _valueCard(
          Icons.workspace_premium_rounded,
          'شهادة حج وعمرة باسمك وصورتك',
          'تصميمان فاخران باسمك وصورتك إن أحببت وتاريخ رحلتك. '
              'افتحها بملء الشاشة وشاركها مع أهلك في واتساب والحالات.',
          _sampleCertificate(),
        ),
        _valueCard(
          Icons.medication_rounded,
          'أدويتي وصحتي بلا نسيان',
          'بطاقة صحية بفصيلة دمك وحساسيتك وأمراضك، وأدويتك مرتبة '
              'صباحا ومساء مع علامة أخذتها اليوم، حتى لا تنسى ولا تكرر '
              'الجرعة. مهمة جدا لكبار السن ومرافقيهم.',
          null,
        ),
        _valueCard(
          Icons.event_available_rounded,
          'مواعيدي وأرقامي المهمة',
          'طيرانك وفندقك ولقاء مجموعتك وزيارة الروضة مرتبة بالتاريخ '
              'مع كم بقي عليها، وأرقام مرافقك وقائد مجموعتك وفندقك '
              'بزر اتصال واحد، وبلا إنترنت.',
          null,
        ),
        _valueCard(
          Icons.checklist_rounded,
          'قائمة تجهيز لا تنسى شيئا',
          '24 شيئا مهما قبل السفر، تعلم عليها واحدا واحدا '
              'حتى تجهز حقيبتك باطمئنان.',
          null,
        ),
        _valueCard(
          Icons.block_rounded,
          'بلا إعلانات لمدة شهر',
          'تختفي كل الإعلانات من التطبيق لمدة شهر كامل من يوم الشراء، '
              'والباقة نفسها تبقى لك مدى الحياة. وكل محتوى '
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
                'لا اشتراك ولا تجديد ولا دفع شهري. الباقة مدى الحياة، '
                'والإعلانات تختفي لمدة شهر من يوم الشراء. معلوماتك في هاتفك، '
                'ودعاء أهلك يصل إلى التطبيق ثم يحذف من الخادم.',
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
                  'ملف كامل باسمك فيه كل خطوات رحلتك، وخطة مفصلة لكل يوم، وبطاقة أمان، وسجل دعاء برابط، وأدويتك ومواعيدك، وشهادة باسمك وصورتك.',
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
    // Sample data only, in memory. Nothing typed or tapped in the
    // demo is saved, shared or usable; buying unlocks real use.
    _name.text = 'محمد عبد الله';
    _phone.text = '0555 000 0000';
    _companion.text = 'ابني أحمد';
    _companionPhone.text = '0555 111 1111';
    _hotel.text = 'فندق قرب الحرم - مكة المكرمة';
    _health.text = 'أتناول دواء الضغط صباحا';
    _duas = [
      {'name': 'أمي', 'text': 'ادع لي بالشفاء والعافية', 'done': true},
      {'name': 'أخي أحمد', 'text': 'ادع لي بالرزق الحلال', 'done': false},
      {'name': 'جارتي أم سارة', 'text': 'ادع لابني بالنجاح', 'done': false},
    ];
    _photos = [];
    _checked = {'جواز السفر والتأشيرة', 'حجز الفندق والطيران'};
    _planDone = {};
    _expenses = [
      {'label': 'نقل من المطار', 'amount': 120},
      {'label': 'طعام اليوم الأول', 'amount': 65},
    ];
    _startDate = DateTime.now();
    setState(() { _demo = true; _section = 0; });
  }

  Future<void> _exitDemo() async {
    setState(() => _demo = false);
    await _load();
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

  Widget _sampleFile() {
    final chapters = buildPersonalGuide(_guideProfile());
    return Column(children: [
      _dayRow('فصول ملفك', '${chapters.length} فصلا و${guideItemCount(chapters)} خطوة مفصلة باسمك'),
      _dayRow('مثال', chapters[8].title),
      _dayRow('مثال', chapters[9].title),
      _dayRow('مثال', chapters[chapters.length - 4].title),
      const Text('في المعاينة ترى الملف كاملا بمثال جاهز، وحفظه PDF باسمك يفتح بعد الشراء.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5)),
    ]);
  }

  PersonalGuideProfile _guideProfile() => PersonalGuideProfile(
        name: _name.text,
        isHajj: _isHajj,
        makkahDays: _makkahDays,
        madinahDays: _madinahDays,
        madinahFirst: _madinahFirst,
        pace: _pace,
        mobility: _mobility,
        hotel: _hotel.text,
        companion: _companion.text,
        companionPhone: _companionPhone.text,
        phone: _phone.text,
        health: _health.text,
        startDateText: _dateText(_startDate),
      );

  Widget _samplePlan() {
    if (_isHajj) {
      return Column(children: [
        _dayRow('يوم التروية', 'منى بهدوء، صلاة وراحة وتجهيز ماء ودواء'),
        _dayRow('يوم عرفة', 'دعاء حتى الغروب، ثم مزدلفة وجمع الحصى'),
        _dayRow('يوم النحر', 'الجمرة ثم الحلق وطواف الإفاضة والسعي'),
        _dayRow('أيام التشريق', 'المبيت بمنى والرمي بعد الزوال، ثم طواف الوداع'),
      ]);
    }
    return Column(children: [
      _dayRow('اليوم 1 - مكة', 'الوصول والراحة، ثم العمرة خطوة خطوة بعدّاد الطواف والسعي'),
      _dayRow('اليوم 2 - مكة', 'الفجر في الحرم، راحة، دعاء الأحباب، والمغرب والعشاء بلا عجلة'),
      _dayRow('اليوم 6 - المدينة', 'الصلاة في المسجد النبوي، فحص موعد الروضة، وزيارة هادئة'),
    ]);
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
    const items = [
      ('الفندق', 'assets/premium/hero_makkah.webp'),
      ('الشهادة', 'assets/premium/certificate_makkah.webp'),
      ('المدينة', 'assets/premium/certificate_madinah.webp'),
      ('مكة', 'assets/premium/hero_makkah.webp'),
    ];
    return Column(children: [
      GridView.count(
        crossAxisCount: 4, shrinkWrap: true,
        physics: const NeverScrollableScrollPhysics(),
        mainAxisSpacing: 8, crossAxisSpacing: 8,
        children: [
          for (final item in items)
            InkWell(
              onTap: () => _openPhoto(label: item.$1, assetPath: item.$2),
              borderRadius: BorderRadius.circular(14),
              child: ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Stack(fit: StackFit.expand, children: [
                  Image.asset(item.$2, fit: BoxFit.cover),
                  Positioned(left: 0, right: 0, bottom: 0, child: Container(
                    color: Colors.black.withValues(alpha: 0.55),
                    padding: const EdgeInsets.symmetric(vertical: 3),
                    child: Text(item.$1, textAlign: TextAlign.center, style: const TextStyle(color: Colors.white, fontSize: 13, fontWeight: FontWeight.bold)),
                  )),
                ]),
              ),
            ),
        ],
      ),
      const SizedBox(height: 8),
      const Text('اضغط أي صورة لتفتح بملء الشاشة. صورك أنت تنسخ داخل التطبيق ولا تضيع.', textAlign: TextAlign.center, style: TextStyle(fontSize: 15, height: 1.5)),
    ]);
  }

  Widget _sampleCertificate() {
    final now = DateTime.now();
    return Column(children: [
      _certDesignPicker(),
      const SizedBox(height: 12),
      RepaintBoundary(key: _certificateKey, child: _certificateCard('محمد عبد الله', '${now.day}/${now.month}/${now.year}')),
      const SizedBox(height: 12),
      OutlinedButton.icon(onPressed: () => _message('المشاركة تفتح بعد الشراء، وبشهادتك أنت'), icon: const Icon(Icons.lock_rounded), label: const Text('المشاركة بعد الشراء'), style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(54), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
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
          if (_certificatePhotoPath != null && File(_certificatePhotoPath!).existsSync())
            Positioned(top: 28, left: 0, right: 0, child: Center(child: CircleAvatar(radius: 52, backgroundColor: const Color(0xFFF3D27A), child: CircleAvatar(radius: 48, backgroundImage: FileImage(File(_certificatePhotoPath!)))))),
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
      (Icons.menu_book_rounded, 'ملفي الكامل'),
      (Icons.medication_rounded, 'أدويتي وصحتي'),
      (Icons.event_available_rounded, 'مواعيدي وأرقامي'),
    ];
    Widget content = Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        if (_section == 0) ..._planSection(),
        if (_section == 1) ..._qrSection(),
        if (_section == 2) ..._duaSection(),
        if (_section == 3) ..._photosSection(),
        if (_section == 4) ..._certificateSection(),
        if (_section == 5) ..._checklistSection(),
        if (_section == 7) HealthSection(demo: !owned, locked: _locked),
        if (_section == 8) ScheduleSection(demo: !owned, locked: _locked),
        if (_section == 6)
          PersonalFileSection(
            profile: _guideProfile(),
            locked: _locked,
            onLockedTap: () => _message('حفظ ملفك PDF باسمك يفتح بعد الشراء'),
          ),
      ],
    );
    if (!owned) {
      // Read-only demo: taps on the sample are absorbed with a clear
      // notice, while vertical drags still scroll the whole page.
      content = GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: () => _message('هذه معاينة فقط. افتح الباقة لتستعملها بمعلوماتك'),
        child: AbsorbPointer(child: content),
      );
    }
    // One scrolling page: the demo banner and the nine cards are NOT
    // static or floating. They scroll away with the page, so the
    // section below gets the full viewing area (Muhammad, 2027-01-02).
    return CustomScrollView(
      controller: _demoScroll,
      slivers: [
        if (!owned)
          SliverToBoxAdapter(
            child: Container(width: double.infinity, color: const Color(0xFFFFF8E1), padding: const EdgeInsets.fromLTRB(16, 12, 16, 12), child: Column(children: [
              const Text('معاينة فقط: هذا مثال جاهز تراه ولا تستعمله. الخطة والتذكيرات وصور الجواز وسجل الدعاء والأدوية والمواعيد والشهادة تفتح بمعلوماتك بعد الشراء.', textAlign: TextAlign.center, style: TextStyle(fontSize: 17, fontWeight: FontWeight.bold, height: 1.5)),
              const SizedBox(height: 10),
              Row(children: [
                Expanded(child: _bigButton(_busy ? 'جار فتح المتجر...' : 'افتحها بمعلوماتي', Icons.lock_open_rounded, _package == null ? null : _buy)),
                const SizedBox(width: 10),
                OutlinedButton(onPressed: _exitDemo, style: OutlinedButton.styleFrom(minimumSize: const Size(110, 68), textStyle: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)), child: const Text('رجوع')),
              ]),
            ])),
          ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(12, 12, 12, 4),
          sliver: SliverToBoxAdapter(
            child: GridView.count(
              crossAxisCount: 3,
              shrinkWrap: true,
              physics: const NeverScrollableScrollPhysics(),
              mainAxisSpacing: 10,
              crossAxisSpacing: 10,
              // Taller cards: the old 1.9 ratio squeezed the label into
              // one short line and long words were cut with an ellipsis.
              childAspectRatio: 1.25,
              children: [
                for (var i = 0; i < sections.length; i++)
                  InkWell(
                    onTap: () {
                      setState(() => _section = i);
                      if (i == 2 && owned) _syncDuas(silent: true);
                      // Bring the chosen section to the top so it gets
                      // the full screen; scroll up to switch sections.
                      WidgetsBinding.instance.addPostFrameCallback((_) {
                        final ctx = _sectionContentKey.currentContext;
                        if (ctx != null) {
                          Scrollable.ensureVisible(
                            ctx,
                            alignment: 0,
                            duration: const Duration(milliseconds: 350),
                            curve: Curves.easeOut,
                          );
                        }
                      });
                    },
                    borderRadius: BorderRadius.circular(16),
                    child: Container(
                      decoration: BoxDecoration(
                        color: _section == i ? AppColors.primary : Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: AppColors.primary),
                      ),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 6),
                        child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                          Icon(sections[i].$1, size: 26, color: _section == i ? Colors.white : AppColors.primary),
                          const SizedBox(height: 4),
                          // Slightly smaller font over two full lines, so
                          // every word shows complete and nothing is cut.
                          Text(sections[i].$2, textAlign: TextAlign.center, maxLines: 2, softWrap: true, style: TextStyle(fontSize: 14, height: 1.25, fontWeight: FontWeight.bold, color: _section == i ? Colors.white : AppColors.textPrimary)),
                        ]),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ),
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
          sliver: SliverToBoxAdapter(
            child: KeyedSubtree(key: _sectionContentKey, child: content),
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

  String _dateText(DateTime? date) => date == null
      ? 'اختر تاريخ بدء الرحلة'
      : '${date.day}/${date.month}/${date.year}';

  Future<void> _pickDate({required bool certificate}) async {
    final now = DateTime.now();
    final picked = await showDatePicker(
      context: context,
      initialDate: (certificate ? _certificateDate : _startDate) ?? now,
      firstDate: DateTime(now.year - 2),
      lastDate: DateTime(now.year + 3),
    );
    if (picked == null) return;
    setState(() {
      if (certificate) {
        _certificateDate = picked;
      } else {
        _startDate = picked;
      }
    });
    await _saveProfile();
  }

  Widget _choiceRow(String title, List<String> labels, int value, ValueChanged<int> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 14),
      child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
        Text(title, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
        const SizedBox(height: 8),
        Wrap(spacing: 8, runSpacing: 8, children: [
          for (var i = 0; i < labels.length; i++)
            ChoiceChip(
              label: Text(labels[i], style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold)),
              selected: value == i,
              onSelected: (_) => onChanged(i),
              selectedColor: AppColors.secondary,
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
            ),
        ]),
      ]),
    );
  }

  List<String> _mobilityTasks() => switch (_mobility) {
        1 => ['راحة بعد كل صلاة، ولا مشي طويل في الحر', 'دواء اليوم في جيبك، وماء معك دائما'],
        2 => ['اسأل عن مدخل الكراسي المتحركة قبل التحرك', 'اتفق مع المرافق على نقطة لقاء واضحة'],
        _ => ['امش بهدوء واترك وقتا إضافيا للزحام'],
      };

  List<String> _makkahTasks(int index, int total) {
    if (index == 0 && !_isHajj) {
      return [
        'الوصول إلى الفندق والراحة قليلا قبل النزول',
        'تأكد من الإحرام والنية والتلبية بهدوء',
        'الطواف 7 أشواط بعدّاد الطواف في هذه الصفحة',
        'صل ركعتين إن تيسر، واشرب ماء زمزم',
        'السعي 7 أشواط بعدّاد السعي، ثم الحلق أو التقصير',
        'عد إلى الفندق وارتح، ولا تجهد نفسك أول يوم',
        ..._mobilityTasks(),
      ];
    }
    final tasks = <String>[
      'صلاة الفجر في الحرم إن استطعت، ثم أذكار الصباح',
      'فطور وراحة في الفندق، وتجهيز ماء ودواء اليوم',
      if (_pace == 0) 'طواف أو دعاء قصير في وقت أخف زحاما',
      if (_pace == 1) 'طواف تطوع أو جلوس للدعاء وقراءة القرآن',
      if (_pace == 2) 'طواف تطوع، ثم زيارة خفيفة قريبة إن كانت مناسبة لك',
      'صلاة الظهر والعصر، واقرأ دعاءين من سجل أحبابك',
      'قبل المغرب: وضوء وماء ونقطة لقاء مع المرافق',
      'المغرب والعشاء في الحرم، ثم عشاء خفيف ونوم مبكر',
      ..._mobilityTasks(),
    ];
    if (index == total - 1) {
      tasks.addAll([
        'تجهيز الحقائب ومراجعة جواز السفر والتذاكر',
        'طواف الوداع قبل مغادرة مكة إن كان آخر يومك فيها',
      ]);
    }
    return tasks;
  }

  List<String> _madinahTasks(int index, int total) {
    final tasks = <String>[
      if (index == 0) 'الوصول والراحة، ثم الصلاة في المسجد النبوي بهدوء',
      if (index > 0) 'صلاة الفجر في المسجد النبوي وأذكار الصباح',
      'تأكد من موعد الروضة الشريفة وتصريحك قبل الذهاب',
      'زيارة السلام بأدب وبلا مزاحمة، وادع لنفسك وأحبابك',
      if (_pace > 0) 'مسجد قباء أو زيارة قريبة إن تيسرت وبلا إجهاد',
      'راحة ظهرا، وصلاة الظهر والعصر في المسجد النبوي',
      'اقرأ دعاءين من سجل أحبابك قبل المغرب',
      'المغرب والعشاء، ثم تجهيز أغراض الغد ونوم مبكر',
      ..._mobilityTasks(),
    ];
    if (index == total - 1) {
      tasks.addAll([
        'مراجعة الحقائب والمستندات وموعد السفر',
        'صلاة أخيرة ووداع هادئ قبل المغادرة',
      ]);
    }
    return tasks;
  }

  List<(String, String, List<String>)> _planDays() {
    final days = <(String, String, List<String>)>[];
    void addCity(String city, int count) {
      for (var i = 0; i < count; i++) {
        final date = _startDate?.add(Duration(days: days.length));
        final dateText = date == null ? '' : ' - ${date.day}/${date.month}';
        days.add((
          'اليوم ${days.length + 1} - $city$dateText',
          city == 'مكة المكرمة' ? 'صلاة وطواف وراحة بلا عجلة' : 'صلاة وزيارة هادئة وراحة',
          city == 'مكة المكرمة' ? _makkahTasks(i, count) : _madinahTasks(i, count),
        ));
      }
    }

    if (_isHajj) {
      days.addAll([
        ('قبل الحج - التجهيز', 'استعد بهدوء وراجع كل شيء', [
          'راجع التصريح والجواز وحجز الفندق والنقل',
          'جهز الإحرام والحزام والدواء والماء',
          'اتفق مع المرافق على نقطة لقاء ورقم بديل',
          'نم جيدا، فأيام الحج تحتاج قوة وصبرا',
          ..._mobilityTasks(),
        ]),
        ('8 ذو الحجة - يوم التروية', 'منى والهدوء', [
          'الإحرام بالحج والتلبية',
          'الذهاب إلى منى مع الحملة أو المرافق',
          'الصلاة قصرا في منى والمبيت فيها',
          'ماء ودواء وشحن الهاتف قبل النوم',
        ]),
        ('9 ذو الحجة - يوم عرفة', 'أعظم يوم للدعاء', [
          'الذهاب إلى عرفة بعد الشروق مع الحملة',
          'الظهر والعصر جمعا وقصرا كما توجهك الحملة',
          'الدعاء والذكر حتى غروب الشمس',
          'بعد الغروب: الذهاب إلى مزدلفة والمبيت فيها',
          'جمع الحصى وتجهيز ماء ودواء الليل',
        ]),
        ('10 ذو الحجة - يوم النحر', 'أعمال كثيرة، خذها خطوة خطوة', [
          'رمي جمرة العقبة في وقتك المخصص',
          'الهدي إن كان عليك، ثم الحلق أو التقصير',
          'طواف الإفاضة والسعي بعدّادي الطواف والسعي',
          'راحة كافية، ولا تزاحم إن كنت متعبا',
          ..._mobilityTasks(),
        ]),
        ('11 و12 ذو الحجة - أيام التشريق', 'منى والرمي بعد الزوال', [
          'المبيت في منى',
          'رمي الجمرات الثلاث بعد الزوال في وقتك المخصص',
          'ذكر ودعاء وراحة وماء كاف',
          'إن تعجلت، غادر منى قبل غروب اليوم الثاني',
        ]),
        ('آخر يوم في مكة', 'الوداع والسفر', [
          'مراجعة الحقائب والمستندات',
          'طواف الوداع قبل مغادرة مكة',
          'التأكد من موعد النقل والمطار',
        ]),
      ]);
      addCity('المدينة المنورة', _madinahDays);
      return days;
    }
    if (_madinahFirst) {
      addCity('المدينة المنورة', _madinahDays);
      addCity('مكة المكرمة', _makkahDays);
    } else {
      addCity('مكة المكرمة', _makkahDays);
      addCity('المدينة المنورة', _madinahDays);
    }
    return days;
  }

  String _planShareText() {
    final buffer = StringBuffer()
      ..writeln('خطة $_journeyMine من باقة نسك')
      ..writeln('الاسم: ${_name.text.trim()}')
      ..writeln('البدء: ${_dateText(_startDate)}')
      ..writeln('الفندق: ${_hotel.text.trim()}')
      ..writeln('المرافق: ${_companion.text.trim()} ${_companionPhone.text.trim()}')
      ..writeln('');
    for (final day in _planDays()) {
      buffer.writeln(day.$1);
      for (final task in day.$3) {
        buffer.writeln('- $task');
      }
      buffer.writeln('');
    }
    return buffer.toString();
  }

  Widget _counterCard(String title, int value, ValueChanged<int> onChanged) {
    return Expanded(
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(children: [
            Text(title, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 6),
            Text('$value من 7', style: const TextStyle(fontSize: 30, fontWeight: FontWeight.bold, color: AppColors.primary)),
            const SizedBox(height: 8),
            ElevatedButton(
              onPressed: value >= 7 ? null : () => onChanged(value + 1),
              style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(56), textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
              child: Text(value >= 7 ? 'اكتمل' : 'أتممت شوطا'),
            ),
            TextButton(onPressed: () => onChanged(0), child: const Text('ابدأ من جديد', style: TextStyle(fontSize: 16))),
          ]),
        ),
      ),
    );
  }

  List<Widget> _planSection() {
    final days = _planDays();
    final totalTasks = days.fold<int>(0, (sum, day) => sum + day.$3.length);
    final doneTasks = days.expand((day) => day.$3.map((task) => '${day.$1}|$task')).where(_planDone.contains).length;
    final todayIndex = _startDate == null
        ? -1
        : DateTime.now().difference(DateTime(_startDate!.year, _startDate!.month, _startDate!.day)).inDays;
    return [
      _title('خطتي الشخصية المفصلة'),
      _journeyChoice(),
      const SizedBox(height: 16),
      const Text(
        'أجب مرة واحدة، وستحصل على خطة كل يوم صباحا وظهرا ومساء، '
        'مع عدّاد طواف وسعي وعبارات طوارئ. كل شيء يبقى في هاتفك.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      _field(_name, 'اسمي الكامل', Icons.person_rounded),
      _field(_phone, 'رقم هاتفي', Icons.phone_rounded, keyboard: TextInputType.phone),
      _field(_companion, 'اسم المرافق', Icons.people_rounded),
      _field(_companionPhone, 'رقم هاتف المرافق', Icons.phone_in_talk_rounded, keyboard: TextInputType.phone),
      _field(_hotel, 'اسم الفندق ومدينته', Icons.hotel_rounded),
      _field(_health, 'ملاحظة صحية مهمة (اختياري)', Icons.medical_information_rounded),
      OutlinedButton.icon(
        onPressed: () => _pickDate(certificate: false),
        icon: const Icon(Icons.calendar_month_rounded, size: 28),
        label: Text('تاريخ بدء الرحلة: ${_dateText(_startDate)}'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(62), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 14),
      if (!_isHajj) _choiceRow('أبدأ من', const ['مكة أولا', 'المدينة أولا'], _madinahFirst ? 1 : 0, (v) => setState(() => _madinahFirst = v == 1)),
      _choiceRow('إيقاع أيامي', const ['هادئ', 'متوازن', 'نشيط'], _pace, (v) => setState(() => _pace = v)),
      _choiceRow('المشي عندي', const ['سهل', 'كبير سن', 'كرسي متحرك'], _mobility, (v) => setState(() => _mobility = v)),
      _stepper('أيامي في مكة', _makkahDays, (v) => setState(() => _makkahDays = v)),
      _stepper('أيامي في المدينة', _madinahDays, (v) => setState(() => _madinahDays = v)),
      _bigButton('احفظ معلوماتي وخطتي', Icons.save_rounded, _saveProfile),
      const SizedBox(height: 12),
      _bigButton('شارك خطتي كاملة مع عائلتي', Icons.share_rounded, () {
        SharePlus.instance.share(ShareParams(text: _planShareText()));
      }),
      const SizedBox(height: 20),
      _title('عدّاد الطواف والسعي'),
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        _counterCard('الطواف', _tawaf, (v) async { setState(() => _tawaf = v); await _saveProfile(); }),
        const SizedBox(width: 10),
        _counterCard('السعي', _sai, (v) async { setState(() => _sai = v); await _saveProfile(); }),
      ]),
      const SizedBox(height: 16),
      ExpansionTile(
        title: const Text('عبارات تنفعني إذا ضعت أو تعبت', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        children: const [
          ListTile(title: Text('أنا تائه، ساعدني من فضلك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), subtitle: Text('I am lost. Please help me.', style: TextStyle(fontSize: 17))),
          ListTile(title: Text('اتصل بمرافقي من فضلك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), subtitle: Text('Please call my companion.', style: TextStyle(fontSize: 17))),
          ListTile(title: Text('أحتاج كرسيا متحركا', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), subtitle: Text('I need a wheelchair, please.', style: TextStyle(fontSize: 17))),
          ListTile(title: Text('أشعر بتعب، أين أقرب مساعدة طبية؟', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), subtitle: Text('I feel unwell. Where is medical help?', style: TextStyle(fontSize: 17))),
          ListTile(title: Text('خذني إلى هذا الفندق من فضلك', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)), subtitle: Text('Please take me to this hotel.', style: TextStyle(fontSize: 17))),
        ],
      ),
      const SizedBox(height: 20),
      _title('أيامي مرتبة خطوة خطوة'),
      Text('أنجزت $doneTasks من $totalTasks مهمة. اضغط أي يوم لفتحه، وعلم على ما فعلته.', style: const TextStyle(fontSize: 18, height: 1.5)),
      const SizedBox(height: 10),
      LinearProgressIndicator(value: totalTasks == 0 ? 0 : doneTasks / totalTasks, minHeight: 14, borderRadius: BorderRadius.circular(20), color: AppColors.primary, backgroundColor: AppColors.primary.withValues(alpha: 0.12)),
      const SizedBox(height: 16),
      if (days.isEmpty) const Text('اختر عدد أيامك في مكة والمدينة لتظهر خطتك.', style: TextStyle(fontSize: 18)),
      for (var i = 0; i < days.length; i++)
        Card(
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18), side: BorderSide(color: i == todayIndex ? AppColors.secondary : Colors.transparent, width: 2.5)),
          child: ExpansionTile(
            initiallyExpanded: i == todayIndex || (todayIndex < 0 && i == 0),
            title: Text(i == todayIndex ? '${days[i].$1} - اليوم' : days[i].$1, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, height: 1.4)),
            subtitle: Text(days[i].$2, style: const TextStyle(fontSize: 16, height: 1.4)),
            childrenPadding: const EdgeInsets.fromLTRB(8, 0, 8, 12),
            children: [
              for (final task in days[i].$3)
                CheckboxListTile(
                  value: _planDone.contains('${days[i].$1}|$task'),
                  onChanged: (value) async {
                    setState(() {
                      final key = '${days[i].$1}|$task';
                      if (value == true) { _planDone.add(key); } else { _planDone.remove(key); }
                    });
                    if (_locked) return;
                    final prefs = await SharedPreferences.getInstance();
                    await prefs.setStringList(_planDoneKey, _planDone.toList());
                  },
                  title: Text(task, style: const TextStyle(fontSize: 18, height: 1.5)),
                  controlAffinity: ListTileControlAffinity.leading,
                ),
            ],
          ),
        ),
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

  String get _duaLink {
    // No phone number in the link. The long code is the private inbox
    // address; share this link only with family you trust.
    return Uri.parse(duaFormUrl).replace(queryParameters: {
      'to': _name.text.trim().isEmpty ? 'صاحب الرحلة' : _name.text.trim(),
      'journey': _isHajj ? 'hajj' : 'umrah',
      'code': _duaCode,
    }).toString();
  }

  /// Fetch duas family sent through the link, store them on this
  /// phone, then delete them from the server. Owner only.
  Future<void> _syncDuas({bool silent = false}) async {
    if (_syncingDuas || _locked || !PurchaseService.packageOwned.value) return;
    _syncingDuas = true;
    try {
      final uri = Uri.parse(duaApiUrl).replace(queryParameters: {'code': _duaCode});
      final response = await http.get(uri).timeout(const Duration(seconds: 20));
      if (response.statusCode != 200) throw StateError('sync ${response.statusCode}');
      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final incoming = (data['duas'] as List? ?? [])
          .map((e) => Map<String, dynamic>.from(e as Map))
          .toList();
      var added = 0;
      final ids = <String>[];
      for (final item in incoming) {
        final id = (item['id'] ?? '').toString();
        final name = (item['name'] ?? '').toString().trim();
        final text = (item['text'] ?? '').toString().trim();
        if (id.isEmpty || name.isEmpty || text.isEmpty) continue;
        ids.add(id);
        final exists = _duas.any((d) => d['serverId'] == id ||
            (d['name'] == name && d['text'] == text));
        if (!exists) {
          _duas.insert(0, {'name': name, 'text': text, 'done': false, 'serverId': id});
          added++;
        }
      }
      if (ids.isNotEmpty) {
        await _saveList(_duasKey, _duas);
        // Delivered: remove from the server so duas do not stay there.
        await http.delete(
          Uri.parse(duaApiUrl),
          headers: {'content-type': 'application/json'},
          body: jsonEncode({'code': _duaCode, 'ids': ids}),
        ).timeout(const Duration(seconds: 20));
      }
      if (!mounted) return;
      setState(() {});
      if (!silent) {
        _message(added > 0 ? 'وصل $added دعاء جديد إلى سجلك' : 'لا دعاء جديد بعد');
      } else if (added > 0) {
        _message('وصل $added دعاء جديد من أحبابك');
      }
    } catch (_) {
      if (mounted && !silent) {
        _message('لم نصل إلى صندوق الدعاء. تحقق من الإنترنت وحاول مرة أخرى');
      }
    } finally {
      _syncingDuas = false;
    }
  }

  Future<void> _importDuaData(String raw) async {
    if (_locked || !PurchaseService.packageOwned.value) {
      _message('سجل الدعاء جزء من باقة نسك. افتح الباقة ليصلك الدعاء هنا');
      return;
    }
    try {
      var value = raw.trim();
      final uri = Uri.tryParse(value);
      if (uri != null && uri.queryParameters['d'] != null) {
        value = uri.queryParameters['d']!;
      }
      final decoded = utf8.decode(base64Url.decode(base64Url.normalize(value)));
      final data = jsonDecode(decoded) as Map<String, dynamic>;
      final name = (data['name'] ?? '').toString().trim();
      final text = (data['text'] ?? '').toString().trim();
      if (name.isEmpty || text.isEmpty) throw const FormatException('empty');
      final exists = _duas.any((d) => d['name'] == name && d['text'] == text);
      if (!exists) {
        setState(() => _duas.insert(0, {'name': name, 'text': text, 'done': false}));
        await _saveList(_duasKey, _duas);
      }
      if (mounted) {
        setState(() => _section = 2);
        _message(exists ? 'هذا الدعاء موجود في سجلك' : 'أضيف دعاء $name إلى سجلك');
      }
    } catch (_) {
      if (mounted) _message('لم أفهم هذا الرابط. انسخه كاملا وحاول مرة أخرى');
    }
  }

  List<Widget> _duaSection() {
    final done = _duas.where((d) => d['done'] == true).length;
    return [
      _title('سجل دعاء أحبابي'),
      const Text(
        'أرسل الرابط لأهلك فقط. يكتبون اسمهم ودعاءهم، فيصل '
        'إلى سجلك هنا تلقائيا، بلا واتساب وبلا نسخ ولصق. '
        'لا يحتاجون إلى تثبيت التطبيق، ولا يظهر رقم هاتفك في الرابط.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 14),
      _bigButton('أرسل رابط طلب الدعاء', Icons.link_rounded, () async {
        await _saveProfile();
        SharePlus.instance.share(ShareParams(
          text: 'السلام عليكم، أنا ذاهب إلى $_journey إن شاء الله.\n'
              'اكتب اسمك وما تريد أن أدعو لك به من هذا الرابط، وسيصلني تلقائيا:\n$_duaLink\n'
              'وسأدعو لك في الحرم بإذن الله.',
        ));
      }),
      const SizedBox(height: 12),
      const Text('الرابط خاص بك، أرسله لأهلك فقط ولا تنشره علنا.',
          textAlign: TextAlign.center, style: TextStyle(fontSize: 16, height: 1.5)),
      const SizedBox(height: 12),
      OutlinedButton.icon(
        onPressed: _syncingDuas ? null : () => _syncDuas(),
        icon: const Icon(Icons.refresh_rounded, size: 28),
        label: const Text('حدّث الآن: هل وصل دعاء جديد؟'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(58), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 20),
      _field(_importDua, 'الصق رابط دعاء وصل إليك', Icons.content_paste_rounded),
      OutlinedButton.icon(
        onPressed: () => _importDuaData(_importDua.text),
        icon: const Icon(Icons.playlist_add_check_rounded, size: 28),
        label: const Text('أضف الدعاء من الرابط'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(58), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 24),
      const Text('أو اكتب دعاء بنفسك:', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
      const SizedBox(height: 12),
      _field(_duaName, 'اسم صاحب الدعاء', Icons.person_rounded),
      _field(_duaText, 'ماذا أدعو له؟', Icons.favorite_rounded),
      _bigButton('أضف هذا الدعاء', Icons.add_rounded, () async {
        if (_duaName.text.trim().isEmpty || _duaText.text.trim().isEmpty) {
          _message('اكتب الاسم والدعاء أولا');
          return;
        }
        setState(() {
          _duas.add({'name': _duaName.text.trim(), 'text': _duaText.text.trim(), 'done': false});
          _duaName.clear();
          _duaText.clear();
        });
        await _saveList(_duasKey, _duas);
      }),
      const SizedBox(height: 20),
      if (_duas.isNotEmpty)
        Text('دعوت لـ $done من ${_duas.length}', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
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
              icon: Icon(_duas[i]['done'] == true ? Icons.check_circle_rounded : Icons.radio_button_unchecked_rounded, size: 38, color: AppColors.primary),
            ),
            title: Text(_duas[i]['name'] as String, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            subtitle: Text(_duas[i]['text'] as String, style: const TextStyle(fontSize: 18, height: 1.5)),
            trailing: Wrap(children: [
              IconButton(
                tooltip: 'تعديل',
                onPressed: () async {
                  final name = TextEditingController(text: _duas[i]['name'] as String);
                  final text = TextEditingController(text: _duas[i]['text'] as String);
                  final saved = await showDialog<bool>(
                    context: context,
                    builder: (context) => AlertDialog(
                      title: const Text('تعديل الدعاء'),
                      content: Column(mainAxisSize: MainAxisSize.min, children: [
                        TextField(controller: name, decoration: const InputDecoration(labelText: 'الاسم')),
                        const SizedBox(height: 12),
                        TextField(controller: text, decoration: const InputDecoration(labelText: 'الدعاء'), maxLines: 3),
                      ]),
                      actions: [
                        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
                        ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
                      ],
                    ),
                  );
                  if (saved == true && name.text.trim().isNotEmpty && text.text.trim().isNotEmpty) {
                    setState(() { _duas[i]['name'] = name.text.trim(); _duas[i]['text'] = text.text.trim(); });
                    await _saveList(_duasKey, _duas);
                  }
                },
                icon: const Icon(Icons.edit_rounded, size: 28),
              ),
              IconButton(
                tooltip: 'حذف',
                onPressed: () async {
                  setState(() => _duas.removeAt(i));
                  await _saveList(_duasKey, _duas);
                },
                icon: const Icon(Icons.delete_rounded, size: 30, color: AppColors.error),
              ),
            ]),
          ),
        ),
    ];
  }

  Future<String> _copyPhoto(String sourcePath, String folder) async {
    final docs = await getApplicationDocumentsDirectory();
    final dir = Directory('${docs.path}/$folder');
    await dir.create(recursive: true);
    final ext = sourcePath.contains('.') ? sourcePath.split('.').last.toLowerCase() : 'jpg';
    final target = '${dir.path}/${DateTime.now().millisecondsSinceEpoch}.$ext';
    await File(sourcePath).copy(target);
    return target;
  }

  void _openPhoto({required String label, String? filePath, String? assetPath}) {
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(children: [
          Positioned.fill(
            child: InteractiveViewer(
              minScale: 0.8,
              maxScale: 5,
              child: Center(
                child: filePath != null
                    ? Image.file(File(filePath), fit: BoxFit.contain)
                    : Image.asset(assetPath!, fit: BoxFit.contain),
              ),
            ),
          ),
          Positioned(
            top: 36, left: 16, right: 16,
            child: Row(children: [
              Expanded(child: Text(label, style: const TextStyle(color: Colors.white, fontSize: 22, fontWeight: FontWeight.bold))),
              IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 36)),
            ]),
          ),
          const Positioned(
            left: 0, right: 0, bottom: 28,
            child: Text('كبر الصورة بإصبعين', textAlign: TextAlign.center, style: TextStyle(color: Colors.white, fontSize: 17)),
          ),
        ]),
      ),
    );
  }

  List<Widget> _photosSection() {
    return [
      _title('صوري المهمة'),
      const Text(
        'احفظ صورة الفندق وجواز السفر والتذكرة ورمز الحجز هنا. '
        'تنسخ داخل التطبيق حتى لا تضيع، واضغط أي صورة لتفتح '
        'بملء الشاشة مع تكبير، حتى بلا إنترنت.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      _bigButton('أضف صورة مهمة', Icons.add_a_photo_rounded, _addPhoto),
      const SizedBox(height: 18),
      if (_demo && _photos.isEmpty) ...[
        const Text('مثال: اضغط الصورة لتفتح بملء الشاشة', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        _samplePhotos(),
        const SizedBox(height: 18),
      ],
      if (_photos.isEmpty)
        const Text('لا صور بعد. اضغط الزر الأخضر وأضف أول صورة.', style: TextStyle(fontSize: 18)),
      for (var i = 0; i < _photos.length; i++)
        Card(
          margin: const EdgeInsets.only(bottom: 14),
          clipBehavior: Clip.antiAlias,
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            if (File(_photos[i]['path'] as String).existsSync())
              InkWell(
                onTap: () => _openPhoto(label: _photos[i]['label'] as String, filePath: _photos[i]['path'] as String),
                child: Stack(children: [
                  Image.file(File(_photos[i]['path'] as String), height: 240, width: double.infinity, fit: BoxFit.cover),
                  const Positioned(right: 12, bottom: 12, child: CircleAvatar(backgroundColor: Colors.black54, child: Icon(Icons.zoom_in_rounded, color: Colors.white))),
                ]),
              )
            else
              const Padding(padding: EdgeInsets.all(20), child: Text('هذه الصورة لم تعد موجودة. أضفها مرة أخرى من الزر الأخضر.', style: TextStyle(fontSize: 17))),
            Padding(
              padding: const EdgeInsets.all(14),
              child: Column(crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(_photos[i]['label'] as String, style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold)),
                const SizedBox(height: 8),
                Wrap(spacing: 8, runSpacing: 8, children: [
                  ElevatedButton.icon(
                    onPressed: File(_photos[i]['path'] as String).existsSync()
                        ? () => _openPhoto(label: _photos[i]['label'] as String, filePath: _photos[i]['path'] as String)
                        : null,
                    icon: const Icon(Icons.fullscreen_rounded),
                    label: const Text('افتح الصورة'),
                  ),
                  OutlinedButton.icon(
                    onPressed: () async {
                      final controller = TextEditingController(text: _photos[i]['label'] as String);
                      final saved = await showDialog<bool>(
                        context: context,
                        builder: (context) => AlertDialog(
                          title: const Text('اسم الصورة'),
                          content: TextField(controller: controller, autofocus: true),
                          actions: [
                            TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('إلغاء')),
                            ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('حفظ')),
                          ],
                        ),
                      );
                      if (saved == true && controller.text.trim().isNotEmpty) {
                        setState(() => _photos[i]['label'] = controller.text.trim());
                        await _saveList(_photosKey, _photos);
                      }
                    },
                    icon: const Icon(Icons.edit_rounded),
                    label: const Text('تعديل الاسم'),
                  ),
                  OutlinedButton.icon(
                    onPressed: File(_photos[i]['path'] as String).existsSync()
                        ? () => SharePlus.instance.share(ShareParams(files: [XFile(_photos[i]['path'] as String)], text: _photos[i]['label'] as String))
                        : null,
                    icon: const Icon(Icons.share_rounded),
                    label: const Text('مشاركة'),
                  ),
                  TextButton.icon(
                    onPressed: () async {
                      final path = _photos[i]['path'] as String;
                      setState(() => _photos.removeAt(i));
                      await _saveList(_photosKey, _photos);
                      try { await File(path).delete(); } catch (_) {}
                    },
                    icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                    label: const Text('حذف', style: TextStyle(color: AppColors.error)),
                  ),
                ]),
              ]),
            ),
          ]),
        ),
    ];
  }

  Future<void> _addPhoto() async {
    final label = await showDialog<String>(
      context: context,
      builder: (context) => SimpleDialog(
        title: const Text('ما هذه الصورة؟', style: TextStyle(fontSize: 22)),
        children: [
          for (final option in ['الفندق', 'جواز السفر', 'التذكرة', 'رمز الحجز', 'بطاقة الأمان', 'صورة أخرى'])
            SimpleDialogOption(
              onPressed: () => Navigator.pop(context, option),
              child: Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Text(option, style: const TextStyle(fontSize: 20))),
            ),
        ],
      ),
    );
    if (label == null || !mounted) return;
    final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 92);
    if (picked == null || !mounted) return;
    try {
      final copied = await _copyPhoto(picked.path, 'premium_photos');
      setState(() => _photos.insert(0, {'label': label, 'path': copied}));
      await _saveList(_photosKey, _photos);
      _message('حفظت الصورة داخل التطبيق. اضغطها لتفتح بملء الشاشة');
    } catch (_) {
      if (mounted) _message('لم تحفظ الصورة. حاول مرة أخرى');
    }
  }

  List<Widget> _certificateSection() {
    final date = _dateText(_certificateDate ?? DateTime.now());
    return [
      _title('شهادة $_journeyMine'),
      const Text(
        'اكتب اسمك، واختر صورتك إن أحببت، ثم افتح الشهادة بملء '
        'الشاشة وشاركها مع أهلك بعد رحلتك.',
        style: TextStyle(fontSize: 18, height: 1.6),
      ),
      const SizedBox(height: 16),
      _field(_name, 'الاسم الذي يظهر في الشهادة', Icons.person_rounded),
      OutlinedButton.icon(
        onPressed: () => _pickDate(certificate: true),
        icon: const Icon(Icons.calendar_month_rounded, size: 28),
        label: Text('تاريخ الشهادة: $date'),
        style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(58), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
      ),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: OutlinedButton.icon(
          onPressed: () async {
            final picked = await ImagePicker().pickImage(source: ImageSource.gallery, imageQuality: 92);
            if (picked == null) return;
            final copied = await _copyPhoto(picked.path, 'premium_certificate');
            setState(() => _certificatePhotoPath = copied);
            await _saveProfile();
          },
          icon: const Icon(Icons.face_rounded),
          label: const Text('أضف صورتي'),
          style: OutlinedButton.styleFrom(minimumSize: const Size.fromHeight(58), textStyle: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
        )),
        if (_certificatePhotoPath != null) ...[
          const SizedBox(width: 10),
          OutlinedButton(
            onPressed: () async {
              setState(() => _certificatePhotoPath = null);
              await _saveProfile();
            },
            style: OutlinedButton.styleFrom(minimumSize: const Size(110, 58)),
            child: const Text('حذف الصورة'),
          ),
        ],
      ]),
      const SizedBox(height: 18),
      _certDesignPicker(),
      const SizedBox(height: 14),
      InkWell(
        onTap: _openCertificate,
        borderRadius: BorderRadius.circular(22),
        child: RepaintBoundary(key: _certificateKey, child: _certificateCard(_name.text.trim(), date)),
      ),
      const SizedBox(height: 10),
      const Text('اضغط الشهادة لتفتح بملء الشاشة', textAlign: TextAlign.center, style: TextStyle(fontSize: 16, color: AppColors.textSecondary)),
      const SizedBox(height: 16),
      _bigButton('شارك شهادتي', Icons.share_rounded, _shareCertificate),
    ];
  }

  void _openCertificate() {
    final date = _dateText(_certificateDate ?? DateTime.now());
    showDialog<void>(
      context: context,
      builder: (context) => Dialog.fullscreen(
        backgroundColor: Colors.black,
        child: Stack(children: [
          Positioned.fill(child: InteractiveViewer(minScale: 0.8, maxScale: 4, child: Center(child: Padding(padding: const EdgeInsets.all(16), child: _certificateCard(_name.text.trim(), date))))),
          Positioned(top: 36, left: 16, child: IconButton(onPressed: () => Navigator.pop(context), icon: const Icon(Icons.close_rounded, color: Colors.white, size: 38))),
        ]),
      ),
    );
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
    final total = _expenses.fold<double>(0, (sum, e) => sum + ((e['amount'] as num?)?.toDouble() ?? 0));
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
                if (value == true) { _checked.add(item); } else { _checked.remove(item); }
              });
              if (_locked) return;
              final prefs = await SharedPreferences.getInstance();
              await prefs.setStringList(_checklistKey, _checked.toList());
            },
            title: Text(item, style: const TextStyle(fontSize: 20, height: 1.4)),
            controlAffinity: ListTileControlAffinity.leading,
            contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          ),
        ),
      const SizedBox(height: 24),
      _title('مصاريف رحلتي'),
      Text('المجموع حتى الآن: ${total.toStringAsFixed(total % 1 == 0 ? 0 : 2)} ريال', style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: AppColors.primary)),
      const SizedBox(height: 14),
      _field(_expenseLabel, 'على ماذا صرفت؟ مثال: نقل أو طعام', Icons.shopping_bag_rounded),
      _field(_expenseAmount, 'المبلغ بالريال', Icons.payments_rounded, keyboard: const TextInputType.numberWithOptions(decimal: true)),
      _bigButton('أضف المصروف', Icons.add_rounded, () async {
        final amount = double.tryParse(_expenseAmount.text.replaceAll(',', '.'));
        if (_expenseLabel.text.trim().isEmpty || amount == null || amount <= 0) {
          _message('اكتب اسم المصروف ومبلغا صحيحا');
          return;
        }
        setState(() {
          _expenses.insert(0, {'label': _expenseLabel.text.trim(), 'amount': amount});
          _expenseLabel.clear();
          _expenseAmount.clear();
        });
        await _saveList(_expensesKey, _expenses);
      }),
      const SizedBox(height: 16),
      for (var i = 0; i < _expenses.length; i++)
        Card(
          margin: const EdgeInsets.only(bottom: 10),
          child: ListTile(
            title: Text(_expenses[i]['label'] as String, style: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
            subtitle: Text('${_expenses[i]['amount']} ريال', style: const TextStyle(fontSize: 17)),
            trailing: TextButton.icon(
              onPressed: () async {
                setState(() => _expenses.removeAt(i));
                await _saveList(_expensesKey, _expenses);
              },
              icon: const Icon(Icons.delete_rounded, color: AppColors.error),
              label: const Text('حذف', style: TextStyle(color: AppColors.error)),
            ),
          ),
        ),
    ];
  }
}

import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:share_plus/share_plus.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/theme/app_colors.dart';

/// Two extra paid sections that complete the 3x3 package grid:
/// medicines & health card, and appointments & important numbers.
/// Everything stays on the device. In the free demo both sections
/// show a ready sample only; nothing is saved or usable.
Widget _title(String text) => Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Text(
        text,
        style: const TextStyle(fontSize: 25, fontWeight: FontWeight.bold, height: 1.4),
      ),
    );

Widget _field(TextEditingController c, String label, IconData icon,
    {TextInputType? keyboard}) {
  return Padding(
    padding: const EdgeInsets.only(bottom: 14),
    child: TextField(
      controller: c,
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

Widget _bigButton(String label, IconData icon, VoidCallback? onPressed) {
  return ElevatedButton.icon(
    onPressed: onPressed,
    icon: Icon(icon, size: 28),
    label: Text(label),
    style: ElevatedButton.styleFrom(
      backgroundColor: AppColors.primary,
      foregroundColor: Colors.white,
      minimumSize: const Size.fromHeight(64),
      textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
}

Widget _chips(List<String> options, String selected, ValueChanged<String> onPick) {
  return Wrap(
    spacing: 10,
    runSpacing: 10,
    children: [
      for (final option in options)
        ChoiceChip(
          label: Text(option, style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
          selected: selected == option,
          onSelected: (_) => onPick(option),
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
        ),
    ],
  );
}

void _message(BuildContext context, String text) {
  ScaffoldMessenger.of(context).showSnackBar(
    SnackBar(content: Text(text, style: const TextStyle(fontSize: 18))),
  );
}

List<Map<String, dynamic>> _decode(String? raw) {
  if (raw == null) return [];
  return (jsonDecode(raw) as List)
      .map((e) => Map<String, dynamic>.from(e as Map))
      .toList();
}

// ------------------------------------------------------------------
// Medicines and health card
// ------------------------------------------------------------------

class HealthSection extends StatefulWidget {
  const HealthSection({super.key, required this.demo, required this.locked});

  final bool demo;
  final bool locked;

  @override
  State<HealthSection> createState() => _HealthSectionState();
}

class _HealthSectionState extends State<HealthSection> {
  static const _key = 'premium_health_v1';
  static const _bloodTypes = ['A+', 'A-', 'B+', 'B-', 'O+', 'O-', 'AB+', 'AB-'];
  static const _times = ['صباحا', 'ظهرا', 'مساء', 'قبل النوم'];

  final _allergies = TextEditingController();
  final _conditions = TextEditingController();
  final _note = TextEditingController();
  final _medName = TextEditingController();
  final _medDose = TextEditingController();
  String _blood = '';
  String _medTime = 'صباحا';
  List<Map<String, dynamic>> _meds = [];
  int _editing = -1;

  String get _today {
    final now = DateTime.now();
    return '${now.year}-${now.month}-${now.day}';
  }

  @override
  void initState() {
    super.initState();
    if (widget.demo) {
      _blood = 'O+';
      _allergies.text = 'حساسية من البنسلين';
      _conditions.text = 'ضغط وسكري';
      _note.text = 'أمشي ببطء وأحتاج راحة بين الصلوات';
      _meds = [
        {'name': 'دواء الضغط', 'dose': 'حبة واحدة', 'time': 'صباحا', 'taken': _today},
        {'name': 'دواء السكري', 'dose': 'حبة بعد الأكل', 'time': 'مساء', 'taken': ''},
      ];
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    for (final c in [_allergies, _conditions, _note, _medName, _medDose]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || !mounted) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    setState(() {
      _blood = data['blood'] ?? '';
      _allergies.text = data['allergies'] ?? '';
      _conditions.text = data['conditions'] ?? '';
      _note.text = data['note'] ?? '';
      _meds = _decode(jsonEncode(data['meds'] ?? []));
    });
  }

  Future<void> _save() async {
    if (widget.locked || widget.demo) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({
        'blood': _blood,
        'allergies': _allergies.text.trim(),
        'conditions': _conditions.text.trim(),
        'note': _note.text.trim(),
        'meds': _meds,
      }),
    );
  }

  Future<void> _addOrEditMed() async {
    if (_medName.text.trim().isEmpty) {
      _message(context, 'اكتب اسم الدواء أولا');
      return;
    }
    final med = {
      'name': _medName.text.trim(),
      'dose': _medDose.text.trim(),
      'time': _medTime,
      'taken': _editing >= 0 ? (_meds[_editing]['taken'] ?? '') : '',
    };
    setState(() {
      if (_editing >= 0) {
        _meds[_editing] = med;
        _editing = -1;
      } else {
        _meds.add(med);
      }
      _medName.clear();
      _medDose.clear();
    });
    await _save();
  }

  Future<void> _shareHealth() async {
    final buffer = StringBuffer('بطاقتي الصحية في رحلتي\n');
    if (_blood.isNotEmpty) buffer.writeln('فصيلة الدم: $_blood');
    if (_allergies.text.trim().isNotEmpty) {
      buffer.writeln('حساسية: ${_allergies.text.trim()}');
    }
    if (_conditions.text.trim().isNotEmpty) {
      buffer.writeln('أمراض مزمنة: ${_conditions.text.trim()}');
    }
    if (_note.text.trim().isNotEmpty) buffer.writeln('ملاحظة: ${_note.text.trim()}');
    if (_meds.isNotEmpty) {
      buffer.writeln('أدويتي:');
      for (final med in _meds) {
        buffer.writeln('- ${med['name']} ${med['dose']} ${med['time']}');
      }
    }
    await SharePlus.instance.share(ShareParams(text: buffer.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final takenToday = _meds.where((m) => m['taken'] == _today).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('أدويتي وصحتي'),
        const Text(
          'بطاقتك الصحية وأدويتك في مكان واحد. علم كل يوم على الدواء '
          'الذي أخذته حتى لا تنسى ولا تكرر الجرعة. كل شيء في هاتفك فقط.',
          style: TextStyle(fontSize: 18, height: 1.6),
        ),
        const SizedBox(height: 18),
        const Text('فصيلة الدم', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        _chips(_bloodTypes, _blood, (value) {
          setState(() => _blood = _blood == value ? '' : value);
          _save();
        }),
        const SizedBox(height: 18),
        _field(_allergies, 'حساسية من دواء أو طعام', Icons.warning_amber_rounded),
        _field(_conditions, 'أمراض مزمنة: ضغط، سكري...', Icons.monitor_heart_rounded),
        _field(_note, 'ملاحظة مهمة لمن يساعدني', Icons.note_alt_rounded),
        _bigButton('احفظ بطاقتي الصحية', Icons.save_rounded, () async {
          await _save();
          if (context.mounted) _message(context, 'حفظت بطاقتك الصحية');
        }),
        const SizedBox(height: 12),
        OutlinedButton.icon(
          onPressed: _shareHealth,
          icon: const Icon(Icons.share_rounded, size: 26),
          label: const Text('شارك بطاقتي الصحية مع مرافقي'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 28),
        _title('أدويتي كل يوم'),
        if (_meds.isNotEmpty) ...[
          Text(
            'أخذت اليوم $takenToday من ${_meds.length}',
            style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, color: AppColors.primary),
          ),
          const SizedBox(height: 12),
          LinearProgressIndicator(
            value: _meds.isEmpty ? 0 : takenToday / _meds.length,
            minHeight: 14,
            borderRadius: BorderRadius.circular(20),
            color: AppColors.primary,
            backgroundColor: AppColors.primary.withValues(alpha: 0.12),
          ),
          const SizedBox(height: 16),
        ],
        for (var i = 0; i < _meds.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(14, 10, 14, 12),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  CheckboxListTile(
                    value: _meds[i]['taken'] == _today,
                    onChanged: (value) async {
                      setState(() => _meds[i]['taken'] = value == true ? _today : '');
                      await _save();
                    },
                    title: Text(
                      '${_meds[i]['name']} - ${_meds[i]['time']}',
                      style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                    ),
                    subtitle: Text(
                      (_meds[i]['dose'] as String? ?? '').isEmpty
                          ? 'علم هنا بعد أخذه اليوم'
                          : '${_meds[i]['dose']} - علم هنا بعد أخذه اليوم',
                      style: const TextStyle(fontSize: 17),
                    ),
                    controlAffinity: ListTileControlAffinity.leading,
                    contentPadding: EdgeInsets.zero,
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _editing = i;
                          _medName.text = _meds[i]['name'] ?? '';
                          _medDose.text = _meds[i]['dose'] ?? '';
                          _medTime = _meds[i]['time'] ?? 'صباحا';
                        }),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('تعديل', style: TextStyle(fontSize: 18)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          setState(() {
                            _meds.removeAt(i);
                            if (_editing == i) _editing = -1;
                          });
                          await _save();
                        },
                        icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                        label: const Text('حذف', style: TextStyle(fontSize: 18, color: AppColors.error)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 8),
        _field(_medName, 'اسم الدواء', Icons.medication_rounded),
        _field(_medDose, 'الجرعة: مثال حبة واحدة بعد الأكل', Icons.medical_services_rounded),
        const Text('متى آخذه؟', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        _chips(_times, _medTime, (value) => setState(() => _medTime = value)),
        const SizedBox(height: 18),
        _bigButton(
          _editing >= 0 ? 'احفظ تعديل الدواء' : 'أضف الدواء',
          Icons.add_rounded,
          _addOrEditMed,
        ),
        const SizedBox(height: 16),
        const Text(
          'ضع أدويتك دائما في حقيبة اليد لا في الحقيبة المشحونة، '
          'وخذ معك كمية تكفي رحلتك وزيادة أيام احتياطا.',
          style: TextStyle(fontSize: 17, height: 1.6),
        ),
      ],
    );
  }
}

// ------------------------------------------------------------------
// Appointments and important numbers
// ------------------------------------------------------------------

class ScheduleSection extends StatefulWidget {
  const ScheduleSection({super.key, required this.demo, required this.locked});

  final bool demo;
  final bool locked;

  @override
  State<ScheduleSection> createState() => _ScheduleSectionState();
}

class _ScheduleSectionState extends State<ScheduleSection> {
  static const _key = 'premium_schedule_v1';
  static const _types = [
    'طيران الذهاب',
    'طيران العودة',
    'دخول الفندق',
    'خروج الفندق',
    'قطار أو نقل',
    'لقاء المجموعة',
    'زيارة الروضة',
    'موعد آخر',
  ];

  final _titleController = TextEditingController();
  final _place = TextEditingController();
  final _contactName = TextEditingController();
  final _contactNumber = TextEditingController();
  String _type = 'طيران الذهاب';
  DateTime? _when;
  List<Map<String, dynamic>> _items = [];
  List<Map<String, dynamic>> _contacts = [];
  int _editingItem = -1;
  int _editingContact = -1;

  @override
  void initState() {
    super.initState();
    if (widget.demo) {
      final now = DateTime.now();
      _items = [
        {
          'type': 'طيران الذهاب',
          'title': 'رحلة إلى جدة',
          'place': 'المطار - صالة المغادرة',
          'when': now.add(const Duration(days: 2, hours: 3)).toIso8601String(),
        },
        {
          'type': 'دخول الفندق',
          'title': 'فندق قرب الحرم',
          'place': 'مكة المكرمة',
          'when': now.add(const Duration(days: 2, hours: 9)).toIso8601String(),
        },
        {
          'type': 'زيارة الروضة',
          'title': 'موعد الروضة الشريفة',
          'place': 'المسجد النبوي',
          'when': now.add(const Duration(days: 6)).toIso8601String(),
        },
      ];
      _contacts = [
        {'name': 'ابني أحمد - المرافق', 'number': '05551111111'},
        {'name': 'قائد المجموعة', 'number': '05552222222'},
        {'name': 'استقبال الفندق', 'number': '0120000000'},
      ];
    } else {
      _load();
    }
  }

  @override
  void dispose() {
    for (final c in [_titleController, _place, _contactName, _contactNumber]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _load() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString(_key);
    if (raw == null || !mounted) return;
    final data = jsonDecode(raw) as Map<String, dynamic>;
    setState(() {
      _items = _decode(jsonEncode(data['items'] ?? []));
      _contacts = _decode(jsonEncode(data['contacts'] ?? []));
    });
  }

  Future<void> _save() async {
    if (widget.locked || widget.demo) return;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(
      _key,
      jsonEncode({'items': _items, 'contacts': _contacts}),
    );
  }

  String _formatWhen(DateTime when) {
    String two(int value) => value.toString().padLeft(2, '0');
    return '${when.day}/${when.month}/${when.year} - ${two(when.hour)}:${two(when.minute)}';
  }

  String _countdown(DateTime when) {
    final now = DateTime.now();
    final today = DateTime(now.year, now.month, now.day);
    final day = DateTime(when.year, when.month, when.day);
    final days = day.difference(today).inDays;
    if (days < 0) return 'مر هذا الموعد';
    if (days == 0) return 'اليوم';
    if (days == 1) return 'غدا';
    return 'بعد $days يوم';
  }

  Future<void> _pickWhen() async {
    final now = DateTime.now();
    final date = await showDatePicker(
      context: context,
      initialDate: _when ?? now,
      firstDate: DateTime(now.year - 1),
      lastDate: DateTime(now.year + 3),
    );
    if (date == null || !mounted) return;
    final time = await showTimePicker(
      context: context,
      initialTime: TimeOfDay.fromDateTime(_when ?? now),
    );
    if (time == null || !mounted) return;
    setState(() {
      _when = DateTime(date.year, date.month, date.day, time.hour, time.minute);
    });
  }

  Future<void> _addOrEditItem() async {
    if (_when == null) {
      _message(context, 'اختر تاريخ الموعد ووقته أولا');
      return;
    }
    final item = {
      'type': _type,
      'title': _titleController.text.trim().isEmpty ? _type : _titleController.text.trim(),
      'place': _place.text.trim(),
      'when': _when!.toIso8601String(),
    };
    setState(() {
      if (_editingItem >= 0) {
        _items[_editingItem] = item;
        _editingItem = -1;
      } else {
        _items.add(item);
      }
      _items.sort((a, b) => (a['when'] as String).compareTo(b['when'] as String));
      _titleController.clear();
      _place.clear();
      _when = null;
    });
    await _save();
  }

  Future<void> _addOrEditContact() async {
    if (_contactName.text.trim().isEmpty || _contactNumber.text.trim().isEmpty) {
      _message(context, 'اكتب الاسم ورقم الهاتف');
      return;
    }
    final contact = {
      'name': _contactName.text.trim(),
      'number': _contactNumber.text.trim(),
    };
    setState(() {
      if (_editingContact >= 0) {
        _contacts[_editingContact] = contact;
        _editingContact = -1;
      } else {
        _contacts.add(contact);
      }
      _contactName.clear();
      _contactNumber.clear();
    });
    await _save();
  }

  Future<void> _call(String number) async {
    final uri = Uri.parse('tel:${number.replaceAll(' ', '')}');
    if (!await launchUrl(uri) && mounted) {
      _message(context, 'تعذر فتح الاتصال');
    }
  }

  Future<void> _shareSchedule() async {
    final buffer = StringBuffer('مواعيد رحلتي وأرقامي المهمة\n');
    for (final item in _items) {
      final when = DateTime.tryParse(item['when'] ?? '');
      buffer.writeln(
        '- ${item['type']}: ${item['title']} ${when == null ? '' : _formatWhen(when)} ${item['place']}',
      );
    }
    for (final contact in _contacts) {
      buffer.writeln('- ${contact['name']}: ${contact['number']}');
    }
    await SharePlus.instance.share(ShareParams(text: buffer.toString()));
  }

  @override
  Widget build(BuildContext context) {
    final sorted = [..._items]
      ..sort((a, b) => (a['when'] as String).compareTo(b['when'] as String));
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        _title('مواعيدي وأرقامي المهمة'),
        const Text(
          'طيرانك وفندقك ولقاء مجموعتك وزيارة الروضة مرتبة بالتاريخ، '
          'مع كم بقي عليها، وأرقام من تحتاجهم بزر اتصال واحد. '
          'كل شيء في هاتفك وبلا إنترنت.',
          style: TextStyle(fontSize: 18, height: 1.6),
        ),
        const SizedBox(height: 20),
        for (final item in sorted)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      Expanded(
                        child: Text(
                          '${item['type']} - ${item['title']}',
                          style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold, height: 1.4),
                        ),
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(
                          color: AppColors.primary.withValues(alpha: 0.12),
                          borderRadius: BorderRadius.circular(30),
                        ),
                        child: Text(
                          _countdown(DateTime.parse(item['when'])),
                          style: const TextStyle(fontSize: 17, fontWeight: FontWeight.bold, color: AppColors.primary),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 6),
                  Text(
                    '${_formatWhen(DateTime.parse(item['when']))}'
                    '${(item['place'] as String? ?? '').isEmpty ? '' : ' - ${item['place']}'}',
                    style: const TextStyle(fontSize: 18),
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _editingItem = _items.indexOf(item);
                          _type = item['type'] ?? 'موعد آخر';
                          _titleController.text = item['title'] ?? '';
                          _place.text = item['place'] ?? '';
                          _when = DateTime.tryParse(item['when'] ?? '');
                        }),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('تعديل', style: TextStyle(fontSize: 18)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          setState(() => _items.remove(item));
                          await _save();
                        },
                        icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                        label: const Text('حذف', style: TextStyle(fontSize: 18, color: AppColors.error)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        const SizedBox(height: 10),
        const Text('نوع الموعد', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
        const SizedBox(height: 10),
        _chips(_types, _type, (value) => setState(() => _type = value)),
        const SizedBox(height: 18),
        _field(_titleController, 'اسم الموعد: مثال رحلة إلى جدة', Icons.event_rounded),
        _field(_place, 'المكان', Icons.place_rounded),
        OutlinedButton.icon(
          onPressed: _pickWhen,
          icon: const Icon(Icons.schedule_rounded, size: 28),
          label: Text(_when == null ? 'اختر التاريخ والوقت' : _formatWhen(_when!)),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(64),
            textStyle: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
          ),
        ),
        const SizedBox(height: 14),
        _bigButton(
          _editingItem >= 0 ? 'احفظ تعديل الموعد' : 'أضف الموعد',
          Icons.add_rounded,
          _addOrEditItem,
        ),
        const SizedBox(height: 30),
        _title('أرقامي المهمة'),
        for (var i = 0; i < _contacts.length; i++)
          Card(
            margin: const EdgeInsets.only(bottom: 12),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 10),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text(
                    _contacts[i]['name'] ?? '',
                    style: const TextStyle(fontSize: 21, fontWeight: FontWeight.bold),
                  ),
                  const SizedBox(height: 4),
                  Text(
                    _contacts[i]['number'] ?? '',
                    style: const TextStyle(fontSize: 19),
                    textDirection: TextDirection.ltr,
                    textAlign: TextAlign.right,
                  ),
                  Row(
                    children: [
                      TextButton.icon(
                        onPressed: () => _call(_contacts[i]['number'] ?? ''),
                        icon: const Icon(Icons.call_rounded),
                        label: const Text('اتصال', style: TextStyle(fontSize: 19, fontWeight: FontWeight.bold)),
                      ),
                      TextButton.icon(
                        onPressed: () => setState(() {
                          _editingContact = i;
                          _contactName.text = _contacts[i]['name'] ?? '';
                          _contactNumber.text = _contacts[i]['number'] ?? '';
                        }),
                        icon: const Icon(Icons.edit_rounded),
                        label: const Text('تعديل', style: TextStyle(fontSize: 18)),
                      ),
                      TextButton.icon(
                        onPressed: () async {
                          setState(() => _contacts.removeAt(i));
                          await _save();
                        },
                        icon: const Icon(Icons.delete_rounded, color: AppColors.error),
                        label: const Text('حذف', style: TextStyle(fontSize: 18, color: AppColors.error)),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          ),
        _field(_contactName, 'الاسم: مثال قائد المجموعة', Icons.person_rounded),
        _field(
          _contactNumber,
          'رقم الهاتف',
          Icons.phone_rounded,
          keyboard: TextInputType.phone,
        ),
        _bigButton(
          _editingContact >= 0 ? 'احفظ تعديل الرقم' : 'أضف الرقم',
          Icons.add_rounded,
          _addOrEditContact,
        ),
        const SizedBox(height: 14),
        OutlinedButton.icon(
          onPressed: _shareSchedule,
          icon: const Icon(Icons.share_rounded, size: 26),
          label: const Text('شارك مواعيدي وأرقامي مع أهلي'),
          style: OutlinedButton.styleFrom(
            minimumSize: const Size.fromHeight(60),
            textStyle: const TextStyle(fontSize: 19, fontWeight: FontWeight.bold),
          ),
        ),
      ],
    );
  }
}

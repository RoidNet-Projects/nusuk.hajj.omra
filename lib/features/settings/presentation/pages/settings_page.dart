import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:in_app_review/in_app_review.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key});

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  String _version = '';

  @override
  void initState() {
    super.initState();
    _loadVersion();
  }

  Future<void> _loadVersion() async {
    final info = await PackageInfo.fromPlatform();
    setState(() {
      _version = 'Version ${info.version} (Build ${info.buildNumber})';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('الإعدادات')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          _buildSection('عام', [
            _buildTile(Icons.language, 'اللغة', 'العربية', () {}),
          ]),
          _buildSection('التطبيق', [
            _buildTile(Icons.star_rate, 'قيم التطبيق', null, _rateApp),
            _buildTile(Icons.feedback, 'أرسل اقتراحاً', null, _showFeedbackDialog),
            _buildTile(Icons.share, 'شارك التطبيق', null, _shareApp),
          ]),
          _buildSection('معلومات', [
            _buildTile(Icons.privacy_tip, 'سياسة الخصوصية', null, () => _launchUrl(AppConfig.privacyPolicyUrl)),
            _buildTile(Icons.description, 'شروط الاستخدام', null, () => _launchUrl(AppConfig.termsOfUseUrl)),
            if (AppConfig.isReligiousApp)
              _buildTile(Icons.school, 'أكاديمية اقرأ', null, () => _launchUrl(AppConfig.iqraUrl)),
          ]),
          const SizedBox(height: 32),
          _buildFooter(),
        ],
      ),
    );
  }

  Widget _buildSection(String title, List<Widget> tiles) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
          child: Text(title, style: AppTypography.labelSmall),
        ),
        Card(
          child: Column(children: tiles),
        ),
        const SizedBox(height: 16),
      ],
    );
  }

  Widget _buildTile(IconData icon, String title, String? trailing, VoidCallback onTap) {
    return ListTile(
      leading: Icon(icon, color: AppColors.primary),
      title: Text(title, style: AppTypography.bodyMedium),
      trailing: trailing != null 
        ? Text(trailing, style: AppTypography.labelSmall)
        : const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: onTap,
    );
  }

  Widget _buildFooter() {
    return Column(
      children: [
        const Text('Developed by RoidNet', style: AppTypography.labelSmall),
        TextButton(
          onPressed: () => _launchUrl(AppConfig.roidnetUrl),
          child: const Text('www.roidnet.com', style: TextStyle(color: AppColors.primary, fontSize: 12)),
        ),
        const SizedBox(height: 8),
        ElevatedButton.icon(
          onPressed: () => _launchUrl(AppConfig.whatsappUrl),
          icon: const Icon(Icons.chat, size: 18),
          label: const Text('تواصل معنا عبر واتساب'),
          style: ElevatedButton.styleFrom(
            backgroundColor: const Color(0xFF25D366),
            foregroundColor: Colors.white,
          ),
        ),
        const SizedBox(height: 24),
        Text(_version, style: AppTypography.labelSmall),
      ],
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _rateApp() async {
    final InAppReview inAppReview = InAppReview.instance;
    if (await inAppReview.isAvailable()) {
      inAppReview.requestReview();
    }
  }

  void _shareApp() {
    SharePlus.instance.share(ShareParams(text: 'حمل تطبيق ${AppConfig.appNameAr} الآن!\n${AppConfig.roidnetUrl}'));
  }

  void _showFeedbackDialog() {
    // Basic placeholder for feedback dialog
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('أرسل اقتراحاً', textAlign: TextAlign.right),
        content: const TextField(
          decoration: InputDecoration(hintText: 'اكتب رسالتك هنا...'),
          maxLines: 3,
          textAlign: TextAlign.right,
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إلغاء')),
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('إرسال')),
        ],
      ),
    );
  }
}

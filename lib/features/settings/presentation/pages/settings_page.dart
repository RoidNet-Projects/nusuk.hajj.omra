import 'package:flutter/material.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:share_plus/share_plus.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/config/app_config.dart';
import '../../../../core/config/app_routes.dart';
import '../../../../core/services/purchase_service.dart';
import '../../../../core/utils/rating_utils.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/app_update_service.dart';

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
          _buildSection('الإعلانات', [
            _buildTile(
              Icons.block_rounded,
              'إزالة الإعلانات مدى الحياة',
              PurchaseService.adsRemoved.value ? 'مفعّلة' : null,
              () => context.push(AppRoutes.removeAds),
            ),
          ]),
          _buildSection('التطبيق', [
            _buildTile(Icons.system_update_rounded, 'التحقق من التحديثات', null, () => AppUpdateService.checkManuallyFromSettings(context)),
            _buildTile(Icons.star_rate, 'قيم التطبيق', null, _rateApp),
            _buildTile(Icons.feedback, 'أرسل اقتراحاً', null, _showFeedbackDialog),
            _buildTile(Icons.share, 'شارك التطبيق', null, _shareApp),
            _buildTile(Icons.apps, 'تطبيقاتنا', null, () => _launchUrl(AppConfig.appsUrl)),
            _buildTile(
              SvgPicture.asset(
                'assets/icons/whatsapp.svg',
                width: 24,
                height: 24,
                colorFilter: const ColorFilter.mode(Color(0xFF25D366), BlendMode.srcIn),
              ),
              'قناة تطبيقاتنا',
              null,
              () => _launchUrl(AppConfig.whatsappChannelUrl),
            ),
          ]),
          _buildSection('معلومات', [
            _buildTile(Icons.privacy_tip, 'سياسة الخصوصية', null, () => _launchUrl(AppConfig.privacyPolicyUrl)),
            _buildTile(Icons.description, 'شروط الاستخدام', null, () => _launchUrl(AppConfig.termsOfUseUrl)),
            if (AppConfig.isReligiousApp)
              _buildTile(Icons.school, 'أكاديمية اقرأ وارتق', null, () => _launchUrl(AppConfig.iqraUrl)),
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

  Widget _buildTile(dynamic icon, String title, String? trailing, VoidCallback onTap) {
    Widget leadingWidget;
    if (icon is IconData) {
      leadingWidget = Icon(icon, color: AppColors.primary);
    } else if (icon is Widget) {
      leadingWidget = icon;
    } else {
      leadingWidget = const Icon(Icons.link, color: AppColors.primary);
    }

    return ListTile(
      leading: leadingWidget,
      title: Text(title, style: AppTypography.bodyMedium),
      trailing: trailing != null 
        ? Text(trailing, style: AppTypography.labelSmall)
        : const Icon(Icons.arrow_forward_ios, size: 14),
      onTap: onTap,
    );
  }

  Widget _buildFooter() {
    final theme = Theme.of(context);
    final isDark = theme.brightness == Brightness.dark;

    return Column(
      children: [
        Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: isDark
                  ? [
                      AppColors.primary.withValues(alpha: 0.15),
                      AppColors.secondary.withValues(alpha: 0.05),
                    ]
                  : [
                      AppColors.primary.withValues(alpha: 0.05),
                      AppColors.primary.withValues(alpha: 0.02),
                    ],
            ),
            borderRadius: BorderRadius.circular(20),
            border: Border.all(
              color: isDark
                  ? AppColors.secondary.withValues(alpha: 0.2)
                  : AppColors.primary.withValues(alpha: 0.15),
            ),
          ),
          child: Column(
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(12),
                    decoration: BoxDecoration(
                      color: isDark
                          ? AppColors.secondary.withValues(alpha: 0.15)
                          : AppColors.primary.withValues(alpha: 0.1),
                      borderRadius: BorderRadius.circular(14),
                    ),
                    child: Icon(
                      Icons.code_rounded,
                      color: isDark ? AppColors.secondary : AppColors.primary,
                      size: 28,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          'تطوير شركة RoidNet',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                            color: isDark ? Colors.white : Colors.black87,
                          ),
                        ),
                        const SizedBox(height: 4),
                        Text(
                          'لطلب تطوير تطبيق مخصص لأعمالك',
                          style: TextStyle(
                            fontSize: 12,
                            color: isDark ? Colors.grey[400] : Colors.grey[600],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () => _launchUrl(AppConfig.getWhatsappUrl('ar')),
                  icon: const Icon(
                    Icons.chat_outlined,
                    color: Colors.white,
                    size: 20,
                  ),
                  label: const Text(
                    'تواصل معنا عبر واتساب',
                    style: TextStyle(
                      color: Colors.white,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF25D366), // WhatsApp Green
                    padding: const EdgeInsets.symmetric(vertical: 14),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                    elevation: 0,
                  ),
                ),
              ),
              const SizedBox(height: 12),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  TextButton(
                    onPressed: () => _launchUrl(AppConfig.roidnetUrl),
                    child: Text(
                      'www.roidnet.com',
                      style: TextStyle(
                        color: isDark ? AppColors.secondary : AppColors.primary,
                        fontSize: 13,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 24),
        Text(_version, style: AppTypography.labelSmall),
      ],
    );
  }

  Future<void> _launchUrl(String url) async {
    final uri = Uri.parse(url);

    // If it's a WhatsApp link, try to open the app directly first
    if (url.contains('wa.me')) {
      final whatsappNativeUri = Uri.parse('whatsapp://send?phone=${AppConfig.whatsappNumber}');
      if (await canLaunchUrl(whatsappNativeUri)) {
        await launchUrl(whatsappNativeUri);
        return;
      }
    }

    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }

  Future<void> _rateApp() async {
    RatingUtils.showRatingDialog(context);
  }

  void _shareApp() {
    final box = context.findRenderObject() as RenderBox?;
    final sharePositionOrigin = box != null
        ? box.localToGlobal(Offset.zero) & box.size
        : null;
    SharePlus.instance.share(
      ShareParams(
        text: 'حمل تطبيق ${AppConfig.appNameAr} الآن!\n${AppConfig.appStoreUrl}',
        sharePositionOrigin: sharePositionOrigin,
      ),
    );
  }

  void _showFeedbackDialog() {
    RatingUtils.showFeedbackDialog(context);
  }
}

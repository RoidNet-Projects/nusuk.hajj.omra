import 'dart:io';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:in_app_update/in_app_update.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:url_launcher/url_launcher.dart';
import '../widgets/update_dialog_widget.dart';

class RemoteAppUpdateInfo {
  final bool hasUpdate;
  final bool isForceUpdate;
  final String currentVersion;
  final String latestVersion;
  final String minRequiredVersion;
  final String titleAr;
  final String messageAr;
  final String storeUrl;

  RemoteAppUpdateInfo({
    required this.hasUpdate,
    required this.isForceUpdate,
    required this.currentVersion,
    required this.latestVersion,
    required this.minRequiredVersion,
    required this.titleAr,
    required this.messageAr,
    required this.storeUrl,
  });
}

class AppUpdateService {
  static const String _appControlCollection = 'config';
  static const String _appControlDocument = 'app_control';

  /// Main method to check for updates from Firestore
  static Future<RemoteAppUpdateInfo?> checkForUpdates() async {
    try {
      final PackageInfo packageInfo = await PackageInfo.fromPlatform();
      final String currentVersion = packageInfo.version;

      final DocumentSnapshot doc = await FirebaseFirestore.instance
          .collection(_appControlCollection)
          .doc(_appControlDocument)
          .get();

      if (!doc.exists || doc.data() == null) {
        debugPrint('AppUpdateService: No remote app_control configuration found.');
        return null;
      }

      final data = doc.data() as Map<String, dynamic>;

      final String latestVersion = data['latest_version'] ?? currentVersion;
      final String minRequiredVersion = data['min_required_version'] ?? '1.0.0';
      final bool forceUpdateFlag = data['force_update'] ?? false;

      final String titleAr = data['update_title_ar'] ?? 'تحديث جديد متوفر';
      final String messageAr = data['update_message_ar'] ??
          'يتوفر إصدار جديد من التطبيق يحتوي على تحسينات وإصلاحات هامة. يرجى التحديث للحصول على أفضل تجربة.';

      String storeUrl = '';
      if (Platform.isAndroid) {
        storeUrl = data['store_url_android'] ??
            'https://play.google.com/store/apps/details?id=${packageInfo.packageName}';
      } else if (Platform.isIOS) {
        storeUrl = data['store_url_ios'] ?? '';
      } else {
        storeUrl = data['store_url_huawei'] ?? data['store_url_android'] ?? '';
      }

      final bool isCurrentOlderThanLatest = _compareVersions(currentVersion, latestVersion) < 0;
      final bool isCurrentOlderThanMin = _compareVersions(currentVersion, minRequiredVersion) < 0;

      final bool isForceUpdate = isCurrentOlderThanMin || (isCurrentOlderThanLatest && forceUpdateFlag);

      if (isCurrentOlderThanLatest || isForceUpdate) {
        return RemoteAppUpdateInfo(
          hasUpdate: true,
          isForceUpdate: isForceUpdate,
          currentVersion: currentVersion,
          latestVersion: latestVersion,
          minRequiredVersion: minRequiredVersion,
          titleAr: titleAr,
          messageAr: messageAr,
          storeUrl: storeUrl,
        );
      }
    } catch (e) {
      debugPrint('AppUpdateService error during check: $e');
    }
    return null;
  }

  /// Triggers Google Play In-App Update for Android or opens Store URL for other platforms
  static Future<void> performUpdate(BuildContext context, RemoteAppUpdateInfo updateInfo) async {
    if (Platform.isAndroid && !kIsWeb) {
      try {
        final updateAvailable = await InAppUpdate.checkForUpdate();
        if (updateAvailable.updateAvailability == UpdateAvailability.updateAvailable) {
          if (updateInfo.isForceUpdate && updateAvailable.immediateUpdateAllowed) {
            await InAppUpdate.performImmediateUpdate();
            return;
          } else if (updateAvailable.flexibleUpdateAllowed) {
            await InAppUpdate.startFlexibleUpdate();
            await InAppUpdate.completeFlexibleUpdate();
            return;
          }
        }
      } catch (e) {
        debugPrint('InAppUpdate failed, falling back to store URL: $e');
      }
    }

    // Fallback or Non-Android platform: launch store URL
    if (updateInfo.storeUrl.isNotEmpty) {
      final Uri uri = Uri.parse(updateInfo.storeUrl);
      if (await canLaunchUrl(uri)) {
        await launchUrl(uri, mode: LaunchMode.externalApplication);
      }
    }
  }

  /// Prompts update dialog if an update is available
  static Future<void> checkAndShowUpdateDialog(BuildContext context) async {
    final updateInfo = await checkForUpdates();
    if (updateInfo != null && updateInfo.hasUpdate && context.mounted) {
      showDialog(
        context: context,
        barrierDismissible: !updateInfo.isForceUpdate,
        builder: (ctx) => PopScope(
          canPop: !updateInfo.isForceUpdate,
          child: UpdateDialogWidget(updateInfo: updateInfo),
        ),
      );
    }
  }

  /// Manually checks for updates (e.g. from Settings page) and shows SnackBar if no update
  static Future<void> checkManuallyFromSettings(BuildContext context) async {
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(
        content: Row(
          children: [
            SizedBox(
              width: 20,
              height: 20,
              child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
            ),
            SizedBox(width: 12),
            Text('جاري التتحقق من وجود تحديثات...'),
          ],
        ),
        duration: Duration(seconds: 2),
      ),
    );

    final updateInfo = await checkForUpdates();

    if (!context.mounted) return;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();

    if (updateInfo != null && updateInfo.hasUpdate) {
      showDialog(
        context: context,
        barrierDismissible: !updateInfo.isForceUpdate,
        builder: (ctx) => PopScope(
          canPop: !updateInfo.isForceUpdate,
          child: UpdateDialogWidget(updateInfo: updateInfo),
        ),
      );
    } else {
      final packageInfo = await PackageInfo.fromPlatform();
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('أنت تستخدم أحدث إصدار من التطبيق بالفعل (v${packageInfo.version})'),
          backgroundColor: Colors.green[700],
          behavior: SnackBarBehavior.floating,
        ),
      );
    }
  }

  /// Helper to compare semantic versions (e.g., "2.0.3" vs "2.1.0")
  /// Returns < 0 if v1 < v2, > 0 if v1 > v2, 0 if equal
  static int _compareVersions(String v1, String v2) {
    try {
      final parts1 = v1.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();
      final parts2 = v2.split('+').first.split('.').map((e) => int.tryParse(e) ?? 0).toList();

      final maxLength = parts1.length > parts2.length ? parts1.length : parts2.length;
      for (int i = 0; i < maxLength; i++) {
        final val1 = i < parts1.length ? parts1[i] : 0;
        final val2 = i < parts2.length ? parts2[i] : 0;
        if (val1 < val2) return -1;
        if (val1 > val2) return 1;
      }
    } catch (e) {
      debugPrint('Version parse error: $e');
    }
    return 0;
  }
}

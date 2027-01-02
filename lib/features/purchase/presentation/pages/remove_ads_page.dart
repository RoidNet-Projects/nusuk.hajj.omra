import 'package:flutter/material.dart';
import 'package:purchases_flutter/purchases_flutter.dart';

import '../../../../core/config/app_config.dart';
import '../../../../core/services/purchase_service.dart';
import '../../../../core/theme/app_colors.dart';

/// Calm remove-ads page. One lifetime purchase, nothing else changes:
/// all content is already open to everyone.
class RemoveAdsPage extends StatefulWidget {
  const RemoveAdsPage({super.key});

  @override
  State<RemoveAdsPage> createState() => _RemoveAdsPageState();
}

class _RemoveAdsPageState extends State<RemoveAdsPage> {
  Package? _package;
  bool _loading = true;
  bool _busy = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    setState(() {
      _loading = true;
      _error = null;
    });
    final package = await PurchaseService.loadRemoveAdsPackage();
    if (!mounted) return;
    setState(() {
      _package = package;
      _loading = false;
      if (package == null && !PurchaseService.adsRemoved.value) {
        _error = 'الشراء غير متاح حاليًا من المتجر. حاول مرة أخرى لاحقًا.';
      }
    });
  }

  Future<void> _buy() async {
    final package = _package;
    if (package == null || _busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final owned = await PurchaseService.buyRemoveAds(package);
      if (!mounted) return;
      if (owned) {
        _showMessage('تم الشراء. اختفت كل الإعلانات. شكرًا لك.');
      }
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'لم يكتمل الشراء. لم يتم خصم أي مبلغ.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _restore() async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      final (owned, _) = await PurchaseService.restore();
      if (!mounted) return;
      _showMessage(owned
          ? 'تمت استعادة الشراء. اختفت كل الإعلانات.'
          : 'لم نجد شراءً سابقًا على هذا الحساب.');
    } catch (e) {
      if (!mounted) return;
      setState(() => _error = 'لم تتم الاستعادة. حاول مرة أخرى.');
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showMessage(String text) {
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(text)));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('إزالة الإعلانات')),
      body: ValueListenableBuilder<bool>(
        valueListenable: PurchaseService.adsRemoved,
        builder: (context, owned, _) {
          return ListView(
            padding: const EdgeInsets.all(20),
            children: [
              const SizedBox(height: 12),
              Icon(
                owned ? Icons.verified_rounded : Icons.block_rounded,
                size: 72,
                color: AppColors.primary,
              ),
              const SizedBox(height: 20),
              Text(
                owned ? 'الإعلانات مزالة' : 'إزالة الإعلانات مدى الحياة',
                textAlign: TextAlign.center,
                style: const TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                'كل محتوى الحج والعمرة مفتوح للجميع بدون شراء.\n'
                'هذا الشراء يزيل الإعلانات فقط، مرة واحدة وللأبد.\n'
                'باقة نسك الكاملة منتج منفصل بسعر أعلى لمن يريدها.',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 17, height: 1.6),
              ),
              const SizedBox(height: 28),
              if (owned)
                const Text(
                  'شكرًا لدعمك التطبيق.',
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 17),
                )
              else if (_loading)
                const Center(child: CircularProgressIndicator())
              else ...[
                if (_package != null)
                  SizedBox(
                    width: double.infinity,
                    child: ElevatedButton(
                      onPressed: _busy ? null : _buy,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: Colors.white,
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(14),
                        ),
                      ),
                      child: Text(
                        'إزالة الإعلانات مقابل ${_package!.storeProduct.priceString}',
                        style: const TextStyle(
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
                  ),
                const SizedBox(height: 12),
                SizedBox(
                  width: double.infinity,
                  child: OutlinedButton(
                    onPressed: _busy ? null : _restore,
                    style: OutlinedButton.styleFrom(
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(14),
                      ),
                    ),
                    child: const Text(
                      'استعادة شراء سابق',
                      style: TextStyle(fontSize: 16),
                    ),
                  ),
                ),
                if (_error != null) ...[
                  const SizedBox(height: 16),
                  Text(
                    _error!,
                    textAlign: TextAlign.center,
                    style: const TextStyle(fontSize: 15, color: Colors.red),
                  ),
                  TextButton(
                    onPressed: _busy ? null : _load,
                    child: const Text('حاول مرة أخرى'),
                  ),
                ],
              ],
              const SizedBox(height: 24),
              Text(
                AppConfig.appNameAr,
                textAlign: TextAlign.center,
                style: const TextStyle(fontSize: 13, color: Colors.grey),
              ),
            ],
          );
        },
      ),
    );
  }
}

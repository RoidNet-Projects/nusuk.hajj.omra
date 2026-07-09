import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:url_launcher/url_launcher.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/affiliate_offer.dart';

class AffiliateCard extends StatelessWidget {
  final AffiliateOffer offer;
  final double? width;

  const AffiliateCard({
    super.key,
    required this.offer,
    this.width,
  });

  Future<void> _launchUrl(String urlString) async {
    final Uri url = Uri.parse(urlString);
    if (!await launchUrl(url, mode: LaunchMode.externalApplication)) {
      debugPrint('Could not launch $urlString');
    }
  }

  void _showSimOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'اختر مزود شريحة الاتصال (eSIM)',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                _buildCompanyTile(
                  context,
                  title: 'Airalo (موصى به)',
                  logoPath: AppAssets.logoAiralo,
                  url: 'https://airalo.tpx.lt/RTyQ1ew3',
                ),
                const Divider(),
                _buildCompanyTile(
                  context,
                  title: 'Yesim',
                  logoPath: AppAssets.logoYesim,
                  url: 'https://yesim.tpx.lt/PxD0gmmo',
                ),
                const Divider(),
                _buildCompanyTile(
                  context,
                  title: 'Saily',
                  logoPath: AppAssets.logoSaily,
                  url: 'https://saily.tpx.lt/S7VmJVXB',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  void _showCarRentalOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (context) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 24, horizontal: 16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text(
                  'اختر مزود خدمة تأجير السيارات',
                  style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                ),
                const SizedBox(height: 24),
                _buildCompanyTile(
                  context,
                  title: 'Economy Bookings',
                  logoPath: AppAssets.logoEconomyBookings,
                  url: 'https://economybookings.tpx.lt/6Kz9e6Do',
                ),
                const Divider(),
                _buildCompanyTile(
                  context,
                  title: 'GetRentACar',
                  logoPath: AppAssets.logoGetRentacar,
                  url: 'https://getrentacar.tpx.lt/HhYOa2Fj',
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _buildCompanyTile(BuildContext context, {required String title, required String logoPath, required String url}) {
    return ListTile(
      leading: SvgPicture.asset(
        logoPath,
        width: 48,
        height: 48,
      ),
      title: Text(
        title,
        style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
      ),
      trailing: const Icon(Icons.arrow_forward_ios, size: 16, color: Colors.grey),
      onTap: () {
        Navigator.pop(context);
        _launchUrl(url);
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      width: width,
      margin: const EdgeInsets.symmetric(horizontal: 6, vertical: 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        elevation: 2,
        shadowColor: Colors.black12,
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: () {
            if (offer.linkUrl == null) {
              if (offer.title.contains('eSIM')) {
                _showSimOptions(context);
              } else if (offer.title.contains('تأجير')) {
                _showCarRentalOptions(context);
              }
            } else {
              _launchUrl(offer.linkUrl!);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(16.0),
            child: Row(
              children: [
                // Right side: Info (Text and Logos)
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Text(
                        offer.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 18, // Increased font size
                          fontWeight: FontWeight.w800,
                          color: AppColors.primary,
                        ),
                      ),
                      const SizedBox(height: 6),
                      Text(
                        offer.description,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 14, // Increased font size
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                      const Spacer(),
                      // Provider Logos Row
                      Row(
                        children: offer.providerLogos.map((logo) => 
                          Padding(
                            padding: const EdgeInsets.only(left: 12.0),
                            child: SvgPicture.asset(
                              logo,
                              height: 36, 
                            ),
                          )
                        ).toList(),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 12),
                // Left side: 3D Image & Promo Code
                Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Container(
                      width: 90,
                      height: 90,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withValues(alpha: 0.05),
                        borderRadius: BorderRadius.circular(16),
                      ),
                      padding: const EdgeInsets.all(4),
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(12),
                        child: Image.asset(
                          offer.imageUrl,
                          fit: BoxFit.contain,
                        ),
                      ),
                    ),
                    if (offer.promoCode != null) ...[
                      const SizedBox(height: 8),
                      GestureDetector(
                        onTap: () {
                          Clipboard.setData(ClipboardData(text: offer.promoCode!));
                          ScaffoldMessenger.of(context).showSnackBar(
                            const SnackBar(content: Text('تم نسخ كود الخصم!')),
                          );
                        },
                        child: Container(
                          padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                          decoration: BoxDecoration(
                            color: AppColors.primary.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primary, width: 0.5),
                          ),
                          child: Text(
                            'كود: ${offer.promoCode}',
                            style: const TextStyle(
                              fontSize: 12, // Increased font size
                              fontWeight: FontWeight.bold,
                              color: AppColors.primary,
                            ),
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

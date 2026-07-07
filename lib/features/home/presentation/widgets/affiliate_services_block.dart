import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../../../core/constants/app_assets.dart';
import '../../../../core/theme/app_colors.dart';
import '../../domain/models/affiliate_offer.dart';

class AffiliateServicesBlock extends StatelessWidget {
  const AffiliateServicesBlock({super.key});

  final List<AffiliateOffer> offers = const [
    AffiliateOffer(
      title: 'شرائح الاتصال (eSIM)',
      description: 'إنترنت سريع وموثوق في السعودية',
      imageUrl: AppAssets.affSimCard,
      providerLogos: [AppAssets.logoAiralo, AppAssets.logoYesim, AppAssets.logoSaily],
      linkUrl: null, // null means it has multiple options (bottom sheet)
    ),
    AffiliateOffer(
      title: 'حجوزات الفنادق',
      description: 'أفضل الأسعار لإقامتك المريحة',
      imageUrl: AppAssets.affHotel,
      providerLogos: [AppAssets.logoAviasales],
      linkUrl: 'https://aviasales.tpx.lt/SYHbWWC9',
    ),
    AffiliateOffer(
      title: 'حجوزات الطيران',
      description: 'احصل على أفضل أسعار تذاكر الطيران',
      imageUrl: AppAssets.affFlight,
      providerLogos: [AppAssets.logoAviasales],
      linkUrl: 'https://aviasales.tpx.lt/5d6cHtBu',
    ),
    AffiliateOffer(
      title: 'سيارة مع سائق',
      description: 'تنقلات مريحة وآمنة لرحلتك',
      imageUrl: AppAssets.affDriver,
      providerLogos: [AppAssets.logoGetTransfer],
      linkUrl: 'https://gettransfer.tpx.lt/2AcviV4X',
    ),
    AffiliateOffer(
      title: 'تأجير السيارات',
      description: 'خيارات متعددة من السيارات تناسبك',
      imageUrl: AppAssets.affCarRental,
      providerLogos: [AppAssets.logoEconomyBookings, AppAssets.logoGetRentacar],
      linkUrl: null, // multiple options
    ),
    AffiliateOffer(
      title: 'استقبال من المطار',
      description: 'تنقلات مريحة من وإلى المطار عبر Welcome Pickups',
      imageUrl: AppAssets.affTaxi,
      providerLogos: [AppAssets.logoWelcome],
      linkUrl: 'https://tpx.lt/k6tu3fRT',
    ),
    AffiliateOffer(
      title: 'تكاسي ومواصلات',
      description: 'خصم 5% خاص بمستخدمي تطبيق نسك الحج والعمرة مع كود TPO5',
      imageUrl: AppAssets.affTaxi,
      providerLogos: [AppAssets.logoKiwitaxi],
      linkUrl: 'https://kiwitaxi.tpx.lt/AhGbZUgG',
      promoCode: 'TPO5',
    ),
    AffiliateOffer(
      title: 'تعويضات الطيران',
      description: 'تأخرت رحلتك أو ألغيت؟ احصل على تعويضات',
      imageUrl: AppAssets.affFlightCompensation,
      providerLogos: [AppAssets.logoAirHelp],
      linkUrl: 'https://airhelp.tpx.lt/XRCQyEre',
    ),
  ];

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
        width: 40,
        height: 40,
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
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Padding(
          padding: EdgeInsets.symmetric(horizontal: 16.0),
          child: Text(
            'خدمات وعروض السفر',
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 16),
        SizedBox(
          height: 160, // Taller for larger images
          child: ListView.builder(
            cacheExtent: 2000,
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: offers.length,
            itemBuilder: (context, index) {
              final offer = offers[index];
              return _buildElegantCard(context, offer);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildElegantCard(BuildContext context, AffiliateOffer offer) {
    return Container(
      width: 320, // Even wider for better proportions
      margin: const EdgeInsets.symmetric(horizontal: 6),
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
                    children: [
                      Text(
                        offer.title,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: const TextStyle(
                          fontSize: 16,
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
                          fontSize: 12,
                          color: AppColors.textSecondary,
                          height: 1.3,
                        ),
                      ),
                      const Spacer(),
                      // Provider Logos Row
                      Row(
                        children: offer.providerLogos.map((logo) => 
                          Padding(
                            padding: const EdgeInsets.only(left: 8.0),
                            child: SvgPicture.asset(
                              logo,
                              height: 22,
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
                        color: AppColors.primary.withOpacity(0.05),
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
                            color: AppColors.primary.withOpacity(0.1),
                            borderRadius: BorderRadius.circular(8),
                            border: Border.all(color: AppColors.primary, width: 0.5),
                          ),
                          child: Text(
                            'كود: ${offer.promoCode}',
                            style: const TextStyle(
                              fontSize: 10,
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

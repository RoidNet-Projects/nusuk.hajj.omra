import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:url_launcher/url_launcher.dart';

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
      linkUrl: 'https://airalo.tpx.lt/RTyQ1ew3', // Primary
    ),
    AffiliateOffer(
      title: 'حجوزات الطيران والفنادق',
      description: 'أفضل الأسعار لرحلتك',
      imageUrl: AppAssets.affFlight,
      linkUrl: 'https://aviasales.tpx.lt/SYHbWWC9',
    ),
    AffiliateOffer(
      title: 'سيارة مع سائق',
      description: 'تنقلات مريحة وآمنة',
      imageUrl: AppAssets.affTaxi,
      linkUrl: 'https://gettransfer.tpx.lt/2AcviV4X',
    ),
    AffiliateOffer(
      title: 'تأجير السيارات',
      description: 'خيارات متعددة تناسبك',
      imageUrl: AppAssets.affCarRental,
      linkUrl: 'https://economybookings.tpx.lt/6Kz9e6Do',
    ),
    AffiliateOffer(
      title: 'تكاسي ومواصلات',
      description: 'خصم 5% باستخدام الكود TPO5',
      imageUrl: AppAssets.affTaxi, // reuse taxi or something else
      linkUrl: 'https://kiwitaxi.tpx.lt/AhGbZUgG',
      promoCode: 'TPO5',
    ),
    AffiliateOffer(
      title: 'تعويضات الطيران',
      description: 'تأخرت رحلتك؟ احصل على تعويض',
      imageUrl: AppAssets.affFlightCompensation,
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
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر مزود شريحة الاتصال (eSIM)',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.sim_card, color: AppColors.primary),
                title: const Text('Airalo (موصى به)'),
                onTap: () {
                  Navigator.pop(context);
                  _launchUrl('https://airalo.tpx.lt/RTyQ1ew3');
                },
              ),
              ListTile(
                leading: const Icon(Icons.sim_card, color: AppColors.primary),
                title: const Text('Yesim'),
                onTap: () {
                  Navigator.pop(context);
                  _launchUrl('https://yesim.tpx.lt/PxD0gmmo');
                },
              ),
              ListTile(
                leading: const Icon(Icons.sim_card, color: AppColors.primary),
                title: const Text('Saily'),
                onTap: () {
                  Navigator.pop(context);
                  _launchUrl('https://saily.tpx.lt/S7VmJVXB');
                },
              ),
            ],
          ),
        );
      },
    );
  }

  void _showCarRentalOptions(BuildContext context) {
    showModalBottomSheet(
      context: context,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (context) {
        return Padding(
          padding: const EdgeInsets.symmetric(vertical: 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'اختر مزود خدمة تأجير السيارات',
                style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold),
              ),
              const SizedBox(height: 16),
              ListTile(
                leading: const Icon(Icons.directions_car, color: AppColors.primary),
                title: const Text('Economy Bookings'),
                onTap: () {
                  Navigator.pop(context);
                  _launchUrl('https://economybookings.tpx.lt/6Kz9e6Do');
                },
              ),
              ListTile(
                leading: const Icon(Icons.directions_car, color: AppColors.primary),
                title: const Text('GetRentACar'),
                onTap: () {
                  Navigator.pop(context);
                  _launchUrl('https://getrentacar.tpx.lt/HhYOa2Fj');
                },
              ),
              ListTile(
                leading: const Icon(Icons.directions_car, color: AppColors.primary),
                title: const Text('Qeeq'),
                onTap: () {
                  Navigator.pop(context);
                  _launchUrl('https://qeeq.tpx.lt/IikaXR4L');
                },
              ),
            ],
          ),
        );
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
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: AppColors.textPrimary,
            ),
          ),
        ),
        const SizedBox(height: 12),
        SizedBox(
          height: 160,
          child: ListView.builder(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 12),
            itemCount: offers.length,
            itemBuilder: (context, index) {
              final offer = offers[index];
              return _buildOfferCard(context, offer);
            },
          ),
        ),
      ],
    );
  }

  Widget _buildOfferCard(BuildContext context, AffiliateOffer offer) {
    return Container(
      width: 140,
      margin: const EdgeInsets.symmetric(horizontal: 6),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        elevation: 2,
        shadowColor: Colors.black12,
        child: InkWell(
          borderRadius: BorderRadius.circular(16),
          onTap: () {
            if (offer.title.contains('eSIM')) {
              _showSimOptions(context);
            } else if (offer.title.contains('تأجير')) {
              _showCarRentalOptions(context);
            } else {
              _launchUrl(offer.linkUrl);
            }
          },
          child: Padding(
            padding: const EdgeInsets.all(12.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Expanded(
                  child: Image.asset(
                    offer.imageUrl,
                    fit: BoxFit.contain,
                  ),
                ),
                const SizedBox(height: 8),
                Text(
                  offer.title,
                  textAlign: TextAlign.center,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 13,
                    fontWeight: FontWeight.bold,
                    color: AppColors.primary,
                  ),
                ),
                const SizedBox(height: 4),
                Text(
                  offer.description,
                  textAlign: TextAlign.center,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: const TextStyle(
                    fontSize: 10,
                    color: Colors.grey,
                  ),
                ),
                if (offer.promoCode != null) ...[
                  const SizedBox(height: 4),
                  GestureDetector(
                    onTap: () {
                      Clipboard.setData(ClipboardData(text: offer.promoCode!));
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(content: Text('تم نسخ كود الخصم!')),
                      );
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        borderRadius: BorderRadius.circular(4),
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
          ),
        ),
      ),
    );
  }
}

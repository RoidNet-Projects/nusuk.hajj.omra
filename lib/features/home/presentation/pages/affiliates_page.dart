import 'package:flutter/material.dart';

import 'package:flutter/services.dart';

import '../../../../core/theme/app_colors.dart';
import '../../domain/models/affiliate_offer.dart';
import '../widgets/affiliate_card.dart';

class AffiliatesPage extends StatelessWidget {
  const AffiliatesPage({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text(
          'خدمات تهم الحاج والمعتمر',
          style: TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.bold,
            fontSize: 20,
          ),
        ),
        backgroundColor: AppColors.primary,
        foregroundColor: Colors.white,
        systemOverlayStyle: SystemUiOverlayStyle.light,
      ),
      body: ListView.builder(
        padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 10),
        itemCount: AffiliateOffer.allOffers.length,
        itemBuilder: (context, index) {
          final offer = AffiliateOffer.allOffers[index];
          // Provide height explicitly or let it size naturally based on card contents
          return SizedBox(
            height: 160,
            child: AffiliateCard(
              offer: offer,
              width: double.infinity,
            ),
          );
        },
      ),
    );
  }
}

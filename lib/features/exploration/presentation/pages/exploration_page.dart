import 'package:flutter/material.dart';
import 'package:latlong2/latlong.dart';
import '../../../../core/theme/app_colors.dart';
import '../../../../core/theme/app_typography.dart';
import '../../../../core/services/ad_service.dart';
import '../../data/poi_data.dart';
import '../../data/virtual_tour_data.dart';
import '../widgets/osm_map_view.dart';
import 'package:url_launcher/url_launcher.dart';

class ExplorationPage extends StatefulWidget {
  const ExplorationPage({super.key});

  @override
  State<ExplorationPage> createState() => _ExplorationPageState();
}

class _ExplorationPageState extends State<ExplorationPage> with SingleTickerProviderStateMixin {
  late TabController _tabController;
  final DateTime _openedAt = DateTime.now();
  bool _exitAdRequested = false;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 3, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop || _exitAdRequested) return;
        if (DateTime.now().difference(_openedAt) <
            const Duration(seconds: 35)) {
          return;
        }
        _exitAdRequested = true;
        AdService.showInterstitial(reason: 'exploration_complete');
      },
      child: Scaffold(
      appBar: AppBar(
        title: const Text('المستكشف الذكي'),
        centerTitle: true,
        backgroundColor: Colors.white,
        elevation: 0,
        foregroundColor: AppColors.primary,
        bottom: TabBar(
          controller: _tabController,
          isScrollable: true,
          tabAlignment: TabAlignment.center,
          labelColor: AppColors.primary,
          unselectedLabelColor: Colors.grey,
          indicatorColor: AppColors.primary,
          tabs: const [
            Tab(text: 'مكة المكرمة'),
            Tab(text: 'المدينة المنورة'),
            Tab(text: 'المشاعر المقدسة'),
          ],
        ),
      ),
      body: Column(
        children: [
          Expanded(
            child: TabBarView(
              controller: _tabController,
              children: [
                _buildMapTab(PoiData.makkahPois, const LatLng(21.4225, 39.8262)),
                _buildMapTab(PoiData.madinahPois, const LatLng(24.4673, 39.6111)),
                _buildMapTab(PoiData.mashairPois, const LatLng(21.3891, 39.9211), zoom: 13.0),
              ],
            ),
          ),
          _buildVirtualToursSection(),
        ],
      ),
      ),
    );
  }

  Widget _buildMapTab(List pois, LatLng center, {double zoom = 15.0}) {
    return OsmMapView(
      pois: pois as dynamic,
      initialCenter: center,
      initialZoom: zoom,
    );
  }

  Widget _buildVirtualToursSection() {
    return Container(
      height: 220,
      padding: const EdgeInsets.symmetric(vertical: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Padding(
            padding: EdgeInsets.symmetric(horizontal: 16),
            child: Text('جولات افتراضية 360 درجة', style: AppTypography.h3),
          ),
          const SizedBox(height: 12),
          Expanded(
            child: ListView.builder(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              scrollDirection: Axis.horizontal,
              itemCount: virtualTours.length,
              itemBuilder: (context, index) {
                final tour = virtualTours[index];
                return _buildTourCard(tour);
              },
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildTourCard(VirtualTour tour) {
    return Container(
      width: 160,
      margin: const EdgeInsets.symmetric(horizontal: 4),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(16),
        image: DecorationImage(
          image: AssetImage(tour.imageUrl),
          fit: BoxFit.cover,
        ),
      ),
      child: InkWell(
        onTap: () => _launchTour(tour.url),
        borderRadius: BorderRadius.circular(16),
        child: Container(
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(16),
            gradient: LinearGradient(
              begin: Alignment.topCenter,
              end: Alignment.bottomCenter,
                  colors: [
                  Colors.transparent,
                  Colors.black.withValues(alpha: 0.8),
                ],
            ),
          ),
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.end,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                tour.title,
                style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 14),
              ),
              const SizedBox(height: 2),
              Text(
                tour.description,
                maxLines: 2,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white70, fontSize: 10),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _launchTour(String url) async {
    final uri = Uri.parse(url);
    if (await canLaunchUrl(uri)) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

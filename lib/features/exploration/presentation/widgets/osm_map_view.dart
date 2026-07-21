import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:url_launcher/url_launcher.dart';
import '../../domain/models/map_poi.dart';
import '../../../../core/theme/app_colors.dart';

class OsmMapView extends StatefulWidget {
  final List<MapPoi> pois;
  final LatLng initialCenter;
  final double initialZoom;

  const OsmMapView({
    super.key,
    required this.pois,
    required this.initialCenter,
    this.initialZoom = 15.0,
  });

  @override
  State<OsmMapView> createState() => _OsmMapViewState();
}

class _OsmMapViewState extends State<OsmMapView> {
  final MapController _mapController = MapController();

  Future<void> _launchNavigation(MapPoi poi) async {
    final url = 'google.navigation:q=${poi.latitude},${poi.longitude}';
    final fallbackUrl = 'https://www.google.com/maps/search/?api=1&query=${poi.latitude},${poi.longitude}';
    
    if (await canLaunchUrl(Uri.parse(url))) {
      await launchUrl(Uri.parse(url));
    } else if (await canLaunchUrl(Uri.parse(fallbackUrl))) {
      await launchUrl(Uri.parse(fallbackUrl), mode: LaunchMode.externalApplication);
    }
  }

  @override
  Widget build(BuildContext context) {
    return FlutterMap(
      mapController: _mapController,
      options: MapOptions(
        initialCenter: widget.initialCenter,
        initialZoom: widget.initialZoom,
        maxZoom: 18,
        minZoom: 10,
      ),
      children: [
        TileLayer(
          urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png',
          userAgentPackageName: 'com.roidnet.nusuk.hajj.omra',
          evictErrorTileStrategy: EvictErrorTileStrategy.dispose,
          errorTileCallback: (tile, error, stackTrace) {
            debugPrint('OSM tile loading error: $error');
          },
        ),
        MarkerLayer(
          markers: widget.pois.map((poi) {
            return Marker(
              point: LatLng(poi.latitude, poi.longitude),
              width: 80, // Increased width to accommodate text
              height: 70, // Increased height for icon + text
              child: GestureDetector(
                onTap: () => _showPoiDetails(poi),
                child: Column(
                  children: [
                    Container(
                      padding: const EdgeInsets.all(4),
                      decoration: BoxDecoration(
                        color: _getCategoryColor(poi.category),
                        shape: BoxShape.circle,
                        border: Border.all(color: Colors.white, width: 2),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black26,
                            blurRadius: 4,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Icon(
                        poi.icon,
                        color: Colors.white,
                        size: 16,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Container(
                      padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 1),
                      decoration: BoxDecoration(
                        color: Colors.white.withValues(alpha: 0.8),
                        borderRadius: BorderRadius.circular(4),
                        border: Border.all(color: _getCategoryColor(poi.category).withValues(alpha: 0.5), width: 0.5),
                      ),
                      child: Text(
                        poi.name,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 8,
                          fontWeight: FontWeight.bold,
                          color: _getCategoryColor(poi.category),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            );
          }).toList(),
        ),
      ],
    );
  }

  Color _getCategoryColor(PoiCategory category) {
    switch (category) {
      case PoiCategory.gate:
        return Colors.blue;
      case PoiCategory.landmark:
        return AppColors.primary;
      case PoiCategory.service:
        return Colors.redAccent;
      case PoiCategory.mashair:
        return Colors.green;
    }
  }

  void _showPoiDetails(MapPoi poi) {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.transparent,
      builder: (context) {
        return Container(
          padding: const EdgeInsets.all(24),
          decoration: const BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Container(
                    padding: const EdgeInsets.all(8),
                    decoration: BoxDecoration(
                      color: _getCategoryColor(poi.category).withValues(alpha: 0.1),
                      shape: BoxShape.circle,
                    ),
                    child: Icon(poi.icon, color: _getCategoryColor(poi.category)),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      poi.name,
                      style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Text(
                poi.description,
                style: const TextStyle(fontSize: 14, color: Colors.black54),
              ),
              const SizedBox(height: 24),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: () {
                    Navigator.pop(context);
                    _launchNavigation(poi);
                  },
                  icon: const Icon(Icons.navigation_outlined),
                  label: const Text('انتقل إلى الموقع (خرائط جوجل)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                  ),
                ),
              ),
              const SizedBox(height: 12),
            ],
          ),
        );
      },
    );
  }
}

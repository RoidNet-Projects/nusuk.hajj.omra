import 'package:flutter/material.dart';

enum PoiCategory {
  gate,
  landmark,
  service,
  mashair
}

class MapPoi {
  final String id;
  final String name;
  final String description;
  final double latitude;
  final double longitude;
  final PoiCategory category;
  final IconData icon;

  const MapPoi({
    required this.id,
    required this.name,
    required this.description,
    required this.latitude,
    required this.longitude,
    required this.category,
    required this.icon,
  });
}

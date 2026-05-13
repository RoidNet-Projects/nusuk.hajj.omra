import 'package:flutter/material.dart';
import '../domain/models/map_poi.dart';

class PoiData {
  static const List<MapPoi> makkahPois = [
    MapPoi(
      id: 'kaaba',
      name: 'الكعبة المشرفة',
      description: 'قبلة المسلمين ومركز المسجد الحرام',
      latitude: 21.4225,
      longitude: 39.8262,
      category: PoiCategory.landmark,
      icon: Icons.mosque,
    ),
    MapPoi(
      id: 'bab_abdulaziz',
      name: 'باب الملك عبد العزيز',
      description: 'أحد الأبواب الرئيسية للمسجد الحرام',
      latitude: 21.4194,
      longitude: 39.8258,
      category: PoiCategory.gate,
      icon: Icons.door_front_door,
    ),
    MapPoi(
      id: 'bab_fahad',
      name: 'باب الملك فهد',
      description: 'بوابة ضخمة تؤدي إلى التوسعة السعودية الثانية',
      latitude: 21.4211,
      longitude: 39.8242,
      category: PoiCategory.gate,
      icon: Icons.door_front_door,
    ),
    MapPoi(
      id: 'safa',
      name: 'جبل الصفا',
      description: 'بداية السعي بين الصفا والمروة',
      latitude: 21.4220,
      longitude: 39.8290,
      category: PoiCategory.landmark,
      icon: Icons.terrain,
    ),
    MapPoi(
      id: 'marwa',
      name: 'جبل المروة',
      description: 'نهاية السعي بين الصفا والمروة',
      latitude: 21.4248,
      longitude: 39.8285,
      category: PoiCategory.landmark,
      icon: Icons.terrain,
    ),
    MapPoi(
      id: 'hospital_ajyad',
      name: 'مستشفى أجياد الطوارئ',
      description: 'أقرب مستشفى للمسجد الحرام',
      latitude: 21.4185,
      longitude: 39.8270,
      category: PoiCategory.service,
      icon: Icons.local_hospital,
    ),
  ];

  static const List<MapPoi> madinahPois = [
    MapPoi(
      id: 'rawdah',
      name: 'الروضة الشريفة',
      description: 'ما بين بيتي ومنبري روضة من رياض الجنة',
      latitude: 24.4673,
      longitude: 39.6111,
      category: PoiCategory.landmark,
      icon: Icons.star,
    ),
    MapPoi(
      id: 'bab_salam',
      name: 'باب السلام',
      description: 'المدخل الرئيسي للزوار للسلام على النبي ﷺ',
      latitude: 24.4678,
      longitude: 39.6105,
      category: PoiCategory.gate,
      icon: Icons.door_front_door,
    ),
  ];

  static const List<MapPoi> mashairPois = [
    MapPoi(
      id: 'jamarat',
      name: 'منشأة الجمرات',
      description: 'موقع رمي الجمرات في منى',
      latitude: 21.4214,
      longitude: 39.8767,
      category: PoiCategory.mashair,
      icon: Icons.location_on,
    ),
    MapPoi(
      id: 'namira_mosque',
      name: 'مسجد نمرة',
      description: 'يقع في عرفات حيث يصلي الحجاج الظهر والعصر',
      latitude: 21.3508,
      longitude: 39.9515,
      category: PoiCategory.mashair,
      icon: Icons.mosque,
    ),
    MapPoi(
      id: 'mount_mercy',
      name: 'جبل الرحمة',
      description: 'جبل في عرفات يقف عليه الحجاج',
      latitude: 21.3547,
      longitude: 39.9839,
      category: PoiCategory.mashair,
      icon: Icons.terrain,
    ),
  ];
}

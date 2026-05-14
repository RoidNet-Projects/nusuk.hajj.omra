import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'app.dart';
import 'core/services/ad_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase and Ads in parallel
  await Future.wait([
    Firebase.initializeApp().catchError((e) {
      debugPrint('Firebase initialization error: $e');
      return null;
    }),
    AdService.init(),
  ]);

  runApp(
    const ProviderScope(
      child: NusukApp(),
    ),
  );
}

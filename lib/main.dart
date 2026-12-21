import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'app.dart';
import 'core/services/ad_service.dart';
import 'core/services/purchase_service.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Initialize Firebase (blocking but fast)
  try {
    await Firebase.initializeApp();
    // Pass all uncaught "fatal" errors from the framework to Crashlytics
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    // Pass all uncaught asynchronous errors that aren't handled by the Flutter framework to Crashlytics
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }

  // Remove-ads purchase state first (cached entitlement hides ads at once).
  unawaited(PurchaseService.init());

  // Start Ads initialization in background only if privacy is accepted
  try {
    final prefs = await SharedPreferences.getInstance();
    final bool isPrivacyAccepted = prefs.getBool('privacy_accepted') ?? false;
    if (isPrivacyAccepted) {
      unawaited(AdService.init());
    } else {
      debugPrint('AdService: Delaying initialization until privacy policy is accepted.');
    }
  } catch (e) {
    debugPrint('SharedPreferences error: $e');
  }

  runApp(
    const ProviderScope(
      child: NusukApp(),
    ),
  );
}

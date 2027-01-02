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

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  // Bullet-fast cold start (Muhammad 2027-01-02): nothing blocks the
  // first frame. Firebase, purchases and ads all start after it.
  runApp(
    const ProviderScope(
      child: NusukApp(),
    ),
  );
  WidgetsBinding.instance.addPostFrameCallback((_) {
    unawaited(_initServices());
  });
}

Future<void> _initServices() async {
  // Cached purchase state first (hides ads at once for owners),
  // then Firebase/Crashlytics, then ads if privacy is accepted.
  unawaited(PurchaseService.init());
  try {
    await Firebase.initializeApp().timeout(const Duration(seconds: 8));
    FlutterError.onError = (errorDetails) {
      FirebaseCrashlytics.instance.recordFlutterFatalError(errorDetails);
    };
    PlatformDispatcher.instance.onError = (error, stack) {
      FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
      return true;
    };
  } catch (e) {
    debugPrint('Firebase initialization error: $e');
  }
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
}

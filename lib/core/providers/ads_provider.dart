import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../services/ad_service.dart';

final adsEnabledProvider = StateProvider<bool>((ref) => true);

class AdsNotifier extends StateNotifier<bool> {
  AdsNotifier() : super(true);

  void setEnabled(bool enabled) {
    state = enabled;
    AdService.setAdsEnabled(enabled);
  }
}

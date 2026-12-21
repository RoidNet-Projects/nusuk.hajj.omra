import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../services/purchase_service.dart';

class AdsEnabledNotifier extends Notifier<bool> {
  bool _sectionEnabled = true;

  @override
  bool build() {
    void listener() {
      state = _sectionEnabled && !PurchaseService.adsRemoved.value;
    }

    PurchaseService.adsRemoved.addListener(listener);
    ref.onDispose(() => PurchaseService.adsRemoved.removeListener(listener));
    return !PurchaseService.adsRemoved.value;
  }

  void setEnabled(bool enabled) {
    _sectionEnabled = enabled;
    state = enabled && !PurchaseService.adsRemoved.value;
  }
}

final adsEnabledProvider =
    NotifierProvider<AdsEnabledNotifier, bool>(AdsEnabledNotifier.new);
